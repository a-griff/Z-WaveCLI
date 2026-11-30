#ifndef ZWAVECLI_CONTROLLER_SERIAL_H
#define ZWAVECLI_CONTROLLER_SERIAL_H

#include "serial_api.h"
#include <sstream>
#include <iomanip>
#include <cstring>

#include "rf_regions.h"

extern "C" int ozw_query_serial(
    const char* device, char* out, int max)
{
    try
    {
        SerialAPI api(device);
        std::ostringstream info;

        info << "Serial API Information:\n";

        try
        {
            auto r = api.request(0x02);

            if (r.size() < 3)
                throw std::runtime_error("Invalid response");

            info << "  Serial API Version: "
                 << static_cast<unsigned>(r[0]) << "\n";

            info << "  SIS Controller:     "
                 << ((r[1] & 0x08) ? "Yes" : "No")
                 << "\n";
        }
        catch (...)
        {
            info << "  Serial API Version: Unavailable\n";
        }

        try
        {
            auto r = api.request(0x07);

            if (r.size() < 8)
                throw std::runtime_error("Invalid response");

            info << "  Firmware Version:   "
                 << static_cast<unsigned>(r[0]) << "."
                 << static_cast<unsigned>(r[1]) << "\n";
        }
        catch (...)
        {
            info << "  Firmware Version:   Unavailable\n";
        }

        try
        {
            auto r = api.request(0x09);

            if (r.size() < 4)
                throw std::runtime_error("Invalid response");

            info << "  Protocol Version:   "
                 << static_cast<unsigned>(r[1]) << "."
                 << static_cast<unsigned>(r[2]) << "."
                 << static_cast<unsigned>(r[3]) << "\n";
        }
        catch (...)
        {
            info << "  Protocol Version:   Unavailable\n";
        }

        try
        {
            auto r = api.request(0x0B, {0x20});

            if (r.size() != 2 || r[0] != 0x20)
                throw std::runtime_error("Invalid response");

            info << "  RF Region:          "
                 << rf_region_name(r[1])
                 << " (0x"
                 << std::hex << std::uppercase
                 << std::setw(2) << std::setfill('0')
                 << static_cast<unsigned>(r[1])
                 << std::dec << ")\n";
        }
        catch (...)
        {
            info << "  RF Region:          Unavailable\n";
        }

        std::string result = info.str();

        if (!out || max <= 0 ||
            result.size() >= static_cast<size_t>(max))
            return 4;

        std::memcpy(out, result.c_str(),
                    result.size() + 1);

        return 0;
    }
    catch (...)
    {
        return 1;
    }
}

#endif
