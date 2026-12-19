return {
  LrSdkVersion = 14.0,
  LrSdkMinimumVersion = 6.0,

  LrToolkitIdentifier = 'hu.geotagger.lrclassic',
  LrPluginName = 'GeoTagger',
  LrPluginInfoProvider = 'PluginInfoProvider.lua',
  LrPluginInfoUrl = 'https://github.com/bunnyhu/LR-geotagger',
  LrLibraryMenuItems = {
    { title = 'GeoTagger: Write location data to selected photos', file = 'GeoTag.lua' },
    { title = 'GeoTagger: Fill in location data manually (photos without GPS)', file = 'ManualTag.lua' },
  },

  VERSION = { major = 1, minor = 3, revision = 1, build = 21 },
}
