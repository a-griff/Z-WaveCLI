#ifndef ZWAVECLI_SERIAL_API_H
#define ZWAVECLI_SERIAL_API_H

#include <fcntl.h>
#include <unistd.h>
#include <termios.h>
#include <poll.h>
#include <sys/ioctl.h>
#include <sys/file.h>
#include <cerrno>
#include <cstdint>
#include <vector>
#include <stdexcept>
#include <chrono>

class SerialAPI
{
private:
    int fd = -1;

    using Clock = std::chrono::steady_clock;

    void send(const uint8_t* data, size_t length)
    {
        while (length)
        {
            ssize_t n = write(fd, data, length);

            if (n < 0 && errno == EINTR)
                continue;

            if (n <= 0)
                throw std::runtime_error("Serial write failed");

            data += n;
            length -= n;
        }
    }

    void control(uint8_t value)
    {
        send(&value, 1);
    }

    bool receive(uint8_t& value, Clock::time_point deadline)
    {
        while (Clock::now() < deadline)
        {
            auto remaining =
                std::chrono::duration_cast<
                    std::chrono::milliseconds>(
                    deadline - Clock::now()).count();

            if (remaining <= 0)
                return false;

            struct pollfd p = {fd, POLLIN, 0};

            int result = poll(&p, 1, remaining);

            if (result < 0 && errno == EINTR)
                continue;

            if (result == 0)
                return false;

            if (result < 0 ||
                (p.revents & (POLLERR | POLLHUP | POLLNVAL)))
                throw std::runtime_error("Serial poll failed");

            ssize_t n = read(fd, &value, 1);

            if (n == 1)
                return true;

            if (n < 0 && errno != EINTR &&
                errno != EAGAIN)
                throw std::runtime_error("Serial read failed");
        }

        return false;
    }

public:
    explicit SerialAPI(const char* device)
    {
        fd = open(device, O_RDWR | O_NOCTTY |
                          O_NONBLOCK | O_CLOEXEC);

        if (fd < 0)
            throw std::runtime_error("Cannot open serial device");

        try
        {
            if (flock(fd, LOCK_EX | LOCK_NB) < 0)
                throw std::runtime_error("Serial device locked");

            if (ioctl(fd, TIOCEXCL) < 0)
                throw std::runtime_error("Cannot lock serial device");

            struct termios settings;

            if (tcgetattr(fd, &settings) < 0)
                throw std::runtime_error("Cannot read serial settings");

            cfmakeraw(&settings);

            cfsetispeed(&settings, B115200);
            cfsetospeed(&settings, B115200);

            settings.c_cflag &= ~(CSIZE | PARENB |
                                  CSTOPB | CRTSCTS);

            settings.c_cflag |= CS8 | CLOCAL | CREAD;
            settings.c_cc[VMIN] = 0;
            settings.c_cc[VTIME] = 0;

            if (tcsetattr(fd, TCSANOW, &settings) < 0)
                throw std::runtime_error("Cannot configure serial device");

            if (tcflush(fd, TCIFLUSH) < 0)
                throw std::runtime_error("Cannot flush serial input");
        }
        catch (...)
        {
            close(fd);
            fd = -1;
            throw;
        }
    }

    ~SerialAPI()
    {
        if (fd >= 0)
            close(fd);
    }

    SerialAPI(const SerialAPI&) = delete;
    SerialAPI& operator=(const SerialAPI&) = delete;

    std::vector<uint8_t> request(
        uint8_t function,
        const std::vector<uint8_t>& payload = {})
    {
        if (payload.size() > 252)
            throw std::runtime_error("Serial payload too large");

        std::vector<uint8_t> frame = {
            0x01,
            static_cast<uint8_t>(payload.size() + 3),
            0x00,
            function
        };

        frame.insert(frame.end(), payload.begin(), payload.end());

        uint8_t checksum = 0xFF;

        for (size_t i = 1; i < frame.size(); ++i)
            checksum ^= frame[i];

        frame.push_back(checksum);

        for (int attempt = 0; attempt < 3; ++attempt)
        {
            send(frame.data(), frame.size());

            bool acknowledged = false;
            bool retry = false;

            auto deadline = Clock::now() +
                std::chrono::milliseconds(1500);

            uint8_t byte;

            while (receive(byte, deadline))
            {
                if (byte == 0x06)
                {
                    acknowledged = true;

                    deadline = Clock::now() +
                        std::chrono::seconds(5);

                    continue;
                }

                if (!acknowledged &&
                    (byte == 0x15 || byte == 0x18))
                {
                    retry = true;
                    break;
                }

                if (byte != 0x01)
                    continue;

                uint8_t length;

                if (!receive(length, deadline) || length < 3)
                {
                    control(0x15);
                    continue;
                }

                std::vector<uint8_t> response(length);

                for (size_t i = 0; i < length; ++i)
                {
                    if (!receive(response[i], deadline))
                        throw std::runtime_error(
                            "Incomplete serial response");
                }

                uint8_t check = 0xFF ^ length;

                for (uint8_t b : response)
                    check ^= b;

                if (check != 0)
                {
                    control(0x15);
                    continue;
                }

                control(0x06);

                if (acknowledged &&
                    response[0] == 0x01 &&
                    response[1] == function)
                {
                    return std::vector<uint8_t>(
                        response.begin() + 2,
                        response.end() - 1);
                }
            }

            if (acknowledged)
                throw std::runtime_error("Serial response timeout");

            if (!retry)
                throw std::runtime_error("Serial ACK timeout");

            usleep(150000);
        }

        throw std::runtime_error("Serial request rejected");
    }
};

#endif
