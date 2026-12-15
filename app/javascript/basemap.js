// CARTO Voyager basemap: light and Google-Maps-like. It's used in BOTH themes on
// purpose, because users expect a familiar light map even when the chrome is dark.
//
// CARTO watermarks keyless tiles with "API KEY REQUIRED". The key comes from the
// <meta name="carto-basemap-key"> tag (BasemapHelper). Without it, the map still
// renders, just watermarked.
const TILES_URL = "https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png"

export const BASEMAP_ATTRIBUTION = '&copy; <a href="https://carto.com/">CARTO</a>'

export function basemapUrl() {
  const key = document.querySelector('meta[name="carto-basemap-key"]')?.content
  return key ? `${TILES_URL}?key=${encodeURIComponent(key)}` : TILES_URL
}
