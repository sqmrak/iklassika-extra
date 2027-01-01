#include "cpp/cam/hct.h"
#include "cpp/contrast/contrast.h"
#include "cpp/dynamiccolor/material_dynamic_colors.h"
#include "cpp/scheme/scheme_tonal_spot.h"
#include "cpp/utils/utils.h"
#include <cassert>

using namespace material_color_utilities;

int main() {
    const Argb seeds[] = {ArgbFromRgb(0, 113, 227), ArgbFromRgb(210, 40, 80),
                          ArgbFromRgb(30, 180, 80), ArgbFromRgb(0, 0, 0),
                          ArgbFromRgb(255, 255, 255)};
    Argb first = 0;
    Argb first_background = 0;
    for (Argb seed : seeds) {
        for (bool dark : {false, true}) {
            SchemeTonalSpot scheme(Hct(seed), dark, 0.0);
            Argb primary = MaterialDynamicColors::Primary().GetArgb(scheme);
            Argb on_primary = MaterialDynamicColors::OnPrimary().GetArgb(scheme);
            Argb background = MaterialDynamicColors::Background().GetArgb(scheme);
            Argb text = MaterialDynamicColors::OnSurface().GetArgb(scheme);
            assert(RatioOfTones(LstarFromArgb(primary), LstarFromArgb(on_primary)) >= 4.4);
            assert(RatioOfTones(LstarFromArgb(background), LstarFromArgb(text)) >= 4.4);
            Argb ink = dark ? ArgbFromRgb(255, 255, 255) : ArgbFromRgb(28, 18, 36);
            for (Argb field : {MaterialDynamicColors::SurfaceVariant().GetArgb(scheme),
                               MaterialDynamicColors::SecondaryContainer().GetArgb(scheme),
                               dark ? ArgbFromRgb(22, 22, 22) : background}) {
                assert(RatioOfTones(LstarFromArgb(field), LstarFromArgb(ink)) >= 7.0);
            }
            if (!dark && seed == seeds[0]) {
                first = primary;
                first_background = background;
            }
            if (!dark && seed == seeds[1]) {
                assert(primary != first);
                assert(background != first_background);
            }
        }
    }
    return 0;
}
