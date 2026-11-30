#ifndef ZWAVECLI_RF_REGIONS_H
#define ZWAVECLI_RF_REGIONS_H

#include <cstdint>
#include <string>

struct RFRegion
{
    uint8_t code;
    const char* name;
    const char* description;
};

static const RFRegion rf_regions[] =
{
    {0x00, "EU",    "Europe"},
    {0x01, "US",    "United States"},
    {0x02, "ANZ",   "Australia/New Zealand"},
    {0x03, "HK",    "Hong Kong"},
    {0x05, "IN",    "India"},
    {0x06, "IL",    "Israel"},
    {0x07, "RU",    "Russia"},
    {0x08, "CN",    "China"},
    {0x09, "US_LR", "United States Long Range"},
    {0x0B, "EU_LR", "Europe Long Range"},
    {0x20, "JP",    "Japan"},
    {0x21, "KR",    "South Korea"}
};

static std::string rf_region_name(uint8_t code)
{
    for (const auto& region : rf_regions)
    {
        if (region.code == code)
            return region.name;
    }

    if (code == 0xFF)
        return "Undefined";

    if (code == 0xFE)
        return "Read Error";

    return "Unknown";
}

#endif
