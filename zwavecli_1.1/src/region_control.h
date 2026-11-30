#ifndef ZWAVECLI_REGION_CONTROL_H
#define ZWAVECLI_REGION_CONTROL_H

#include "serial_api.h"
#include "rf_regions.h"
#include <iostream>
#include <iomanip>
#include <cstring>

static uint8_t read_rf_region(SerialAPI& api)
{
    auto r = api.request(0x0B, {0x20});

    if (r.size() != 2 || r[0] != 0x20)
        throw std::runtime_error(
            "Invalid RF region response");

    if (r[1] == 0xFE)
        throw std::runtime_error(
            "Controller could not read RF region");

    return r[1];
}

extern "C" int ozw_region_list()
{
    std::cout << "Recognized RF regions:\n";

    for (const auto& region : rf_regions)
    {
        std::cout << "  "
                  << std::left << std::setw(8)
                  << region.name
                  << "0x"
                  << std::right << std::hex
                  << std::uppercase
                  << std::setw(2)
                  << std::setfill('0')
                  << static_cast<unsigned>(region.code)
                  << std::dec << std::setfill(' ')
                  << "  " << region.description
                  << "\n";
    }

    std::cout
        << "\nHardware and firmware support may vary.\n";

    return 0;
}

extern "C" int ozw_region_set(
    const char* device, const char* name)
{
    const RFRegion* target = nullptr;

    for (const auto& region : rf_regions)
    {
        if (std::strcmp(region.name, name) == 0)
        {
            target = &region;
            break;
        }
    }

    if (!target)
    {
        std::cerr << "Unknown RF region: "
                  << name << "\n";
        return 2;
    }

    bool write_attempted = false;

    try
    {
        SerialAPI api(device);

        uint8_t current = read_rf_region(api);

        std::cout << "Current RF region:   "
                  << rf_region_name(current) << "\n";

        std::cout << "Requested RF region: "
                  << target->name << "\n";

        if (current == target->code)
        {
            std::cout
                << "RF region already configured.\n"
                << "No changes made.\n";
            return 0;
        }

        write_attempted = true;

        auto r = api.request(
            0x0B, {0x40, target->code});

        if (r.size() != 2 || r[0] != 0x40)
            throw std::runtime_error(
                "Invalid region change response");

        if (r[1] != 0x01)
            throw std::runtime_error(
                "Controller rejected RF region");

        uint8_t verified = read_rf_region(api);

        if (verified != target->code)
            throw std::runtime_error(
                "RF region readback mismatch");

        std::cout
            << "Configured RF region: "
            << rf_region_name(verified) << "\n"
            << "Configuration verified.\n"
            << "Controller restart required.\n"
            << "Unplug and reconnect the controller.\n";

        return 0;
    }
    catch (const std::exception& e)
    {
        std::cerr << "ERROR: " << e.what() << "\n";

        if (write_attempted)
        {
            std::cerr
                << "Region change not verified.\n"
                << "Check controller query before retrying.\n";
        }

        return write_attempted ? 4 : 1;
    }
}

#endif
