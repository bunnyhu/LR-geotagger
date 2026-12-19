-- Beállítások párbeszédablakok
local LrView = import 'LrView'
local LrBinding = import 'LrBinding'
local LrDialogs = import 'LrDialogs'
local LrTasks = import 'LrTasks'
local LrFunctionContext = import 'LrFunctionContext'
local LrShell = import 'LrShell'
local LrFileUtils = import 'LrFileUtils'

local Cache = require 'Cache'
local Log = require 'Log'
local Config = require 'Config'
local GoogleQuota = require 'GoogleQuota'
local Countries = require 'Countries'
local Direction = require 'Direction'
local T = require('I18n').t

local Settings = {}

local RUN_KEYS = {
  'language', 'poiLanguage', 'cacheRadius', 'useGoogle', 'useWiki', 'usePoi', 'useDirection',
  'poiRadius', 'poiRadiusNoDir', 'minScore',
  'overwrite', 'addKeyword', 'writeCountryCode',
}

local GLOBAL_KEYS = { 'contactEmail', 'googleApiKey', 'exiftoolPath', 'debugLog' }

-- A nyelvválasztó lista elemei. A magyar opció külföldön másként viselkedik a helyneveknél
-- és a nevezetességeknél, ezért a felirata is más (kind: 'place' | 'poi')
local function languageItems(kind)
  return {
    { title = T(kind == 'poi' and 'lang_hu_poi' or 'lang_hu_place'), value = 'hu' },
    { title = T('lang_en'), value = 'en' },
    { title = T('lang_local'), value = 'local' },
  }
end

-- Futás előtti gyors beállító ablak (visszatér: true ha Indítás, false ha Mégse)
function Settings.showRunDialog(totalPhotos)
  return LrFunctionContext.callWithContext('GeoTagger.runSettings', function(context)
    local prefs = Config.get()
    local props = LrBinding.makePropertyTable(context)
    for _, k in ipairs(RUN_KEYS) do props[k] = prefs[k] end

    local f = LrView.osFactory()
    local bind = LrView.bind
    local share = LrView.share

    local function row(label, control)
      return f:row { f:static_text { title = label, width = share('lbl'), alignment = 'right' }, control }
    end

    local contents = f:column {
      bind_to_object = props,
      spacing = f:control_spacing(),
      fill_horizontal = 1,

      f:static_text {
        title = T('run_count', totalPhotos or 0),
        font = '<system/bold>',
      },
      f:separator { fill_horizontal = 1 },

      row(T('lang_place'), f:popup_menu { items = languageItems('place'), value = bind 'language' }),
      row(T('lang_poi'), f:popup_menu { items = languageItems('poi'), value = bind 'poiLanguage' }),
      row('', f:checkbox { title = T('country_code'), value = bind 'writeCountryCode' }),
      row('', f:checkbox { title = T('overwrite'), value = bind 'overwrite' }),
      f:column {
        spacing = 0,
        fill_horizontal = 1,
        f:static_text { title = T('poi_group'), font = '<system/bold>' },
        f:group_box {
          fill_horizontal = 1,
          spacing = f:control_spacing(),
          row(T('keyword_row'), f:checkbox { title = '', value = bind 'addKeyword' }),
          row(T('google_row'), f:checkbox { title = T('google_note'), value = bind 'useGoogle' }),
          row('', f:static_text { title = T('run_google_left', GoogleQuota.remaining()), font = '<system/small>' }),
          row(T('wiki_row'), f:checkbox { title = T('wiki_note'), value = bind 'useWiki' }),
          row(T('overpass_row'), f:checkbox { title = T('overpass_note'), value = bind 'usePoi' }),
          row(T('use_dir'), f:checkbox { title = '', value = bind 'useDirection' }),
          row(T('radius_dir'), f:edit_field { value = bind 'poiRadius', precision = 0, min = 20, max = 3000, width_in_digits = 6 }),
          row(T('radius_nodir'), f:edit_field { value = bind 'poiRadiusNoDir', precision = 0, min = 10, max = 1000, width_in_digits = 6 }),
          row(T('cache_dist'), f:edit_field { value = bind 'cacheRadius', precision = 0, min = 10, max = 5000, width_in_digits = 6 }),

          f:row {
            spacing = f:control_spacing(),
            f:static_text {
              title = T('min_score'),
              alignment = 'right',
              width = LrView.share 'label_width',
            },
            f:static_text {
              title = bind {
                key = 'minScore',
                transform = function(v)
                  return string.format('%.2f', tonumber(v) or 0.30)
                end,
              },
              width = 40,
            },
            f:static_text { title = T('far'), font = '<system/small>' },
            f:slider {
              value = bind 'minScore',
              min = 0.05,
              max = 1.00,
              integral = false, -- tizedes értékeket is engedélyez
              width = 160,
            },
            f:static_text { title = T('near'), font = '<system/small>' },
          },
        },
      },
    }

    local result = LrDialogs.presentModalDialog {
      title = T('run_title'),
      contents = contents,
      actionVerb = T('run_start'),
      cancelVerb = T('cancel'),
    }
    if result == 'ok' then
      for _, k in ipairs(RUN_KEYS) do prefs[k] = props[k] end
      return true
    end
    return false
  end)
end

-- Kézi kitöltés ablaka (GPS nélküli képekhez). Visszatér: az értékek táblája, vagy nil (Mégse)
local MANUAL_KEYS = {
  'manualUsePoi', 'manualPoi', 'manualUseState', 'manualState', 'manualUseCity', 'manualCity',
  'manualUseCountry', 'manualCountry', 'manualUseCountryCode', 'manualCountryCode', 'manualOverwrite', 'manualAddKeyword',
}

function Settings.showManualDialog(noGpsCount, totalCount)
  return LrFunctionContext.callWithContext('GeoTagger.manual', function(context)
    local prefs = Config.get()
    local props = LrBinding.makePropertyTable(context)
    for _, k in ipairs(MANUAL_KEYS) do props[k] = prefs[k] end

    local f = LrView.osFactory()
    local bind = LrView.bind
    local share = LrView.share

    -- Az országlista nyelve a helynevek nyelve; 'local' esetén angol
    local countryLang = (prefs.language == 'hu') and 'hu' or 'en'

    -- Ország név <-> kód összekapcsolás (a kézzel beírt és a listából választott érték is működik)
    props:addObserver('manualCountry', function(properties, key, newValue)
      local code = Countries.codeOf(newValue)
      if code then
        if properties.manualCountryCode ~= code then properties.manualCountryCode = code end
        if not properties.manualUseCountryCode then properties.manualUseCountryCode = true end
        if not properties.manualUseCountry then properties.manualUseCountry = true end
      end
    end)
    props:addObserver('manualCountryCode', function(properties, key, newValue)
      local code = tostring(newValue or ''):gsub('^%s+', ''):gsub('%s+$', ''):upper()
      if #code == 2 and Countries.isCode(code) and tostring(properties.manualCountry or ''):match('^%s*$') then
        properties.manualCountry = Countries.nameOf(code, countryLang)
        properties.manualUseCountry = true
      end
    end)

    -- Jelölőnégyzet + szövegmező: a mező csak bejelölt állapotban szerkeszthető
    local function fieldRow(useKey, textKey, label)
      return f:row {
        f:checkbox { title = label, value = bind(useKey), width = share('mlbl') },
        f:edit_field { value = bind(textKey), enabled = bind(useKey), width_in_chars = 34 },
      }
    end

    local contents = f:column {
      bind_to_object = props,
      spacing = f:control_spacing(),
      fill_horizontal = 1,
      f:static_text { title = T('manual_info', noGpsCount or 0, totalCount or 0), font = '<system/bold>' },
      f:separator { fill_horizontal = 1 },
      fieldRow('manualUsePoi', 'manualPoi', T('manual_poi')),
      fieldRow('manualUseState', 'manualState', T('manual_state')),
      fieldRow('manualUseCity', 'manualCity', T('manual_city')),
      f:row {
        f:checkbox { title = T('manual_country'), value = bind 'manualUseCountry', width = share('mlbl') },
        f:combo_box { value = bind 'manualCountry', enabled = bind 'manualUseCountry',
                      items = Countries.names(countryLang), width_in_chars = 32 },
      },
      f:row {
        f:checkbox { title = T('manual_country_code'), value = bind 'manualUseCountryCode', width = share('mlbl') },
        f:edit_field { value = bind 'manualCountryCode', enabled = bind 'manualUseCountryCode', width_in_chars = 4 },
        f:static_text { title = T('manual_country_hint'), enabled = false },
      },
      f:separator { fill_horizontal = 1 },
      f:checkbox { title = T('manual_keyword'), value = bind 'manualAddKeyword' },
      f:checkbox { title = T('manual_overwrite'), value = bind 'manualOverwrite' },
    }

    local result = LrDialogs.presentModalDialog {
      title = T('manual_title'),
      contents = contents,
      actionVerb = T('manual_start'),
      cancelVerb = T('cancel'),
    }
    if result ~= 'ok' then return nil end
    local values = {}
    for _, k in ipairs(MANUAL_KEYS) do
      values[k] = props[k]
      prefs[k] = props[k]  -- az utoljára használt értékek megmaradnak
    end
    return values
  end)
end

-- Általános / technikai beállítások (a Plug-in Manager panel helyett használható önálló ablak)
function Settings.show()
  return LrFunctionContext.callWithContext('GeoTagger.settings', function(context)
    local prefs = Config.get()
    local props = LrBinding.makePropertyTable(context)
    for _, k in ipairs(GLOBAL_KEYS) do props[k] = prefs[k] end

    local f = LrView.osFactory()
    local bind = LrView.bind
    local share = LrView.share

    local function row(label, control)
      return f:row { f:static_text { title = label, width = share('lbl'), alignment = 'right' }, control }
    end

    local contents = f:column {
      bind_to_object = props,
      spacing = f:control_spacing(),
      fill_horizontal = 1,

      row(T('contact_email'), f:edit_field { value = bind 'contactEmail', width_in_chars = 32 }),
      row(T('google_key'), f:edit_field { value = bind 'googleApiKey', width_in_chars = 32 }),
      row(T('exiftool_path'), f:row {
        f:edit_field { value = bind 'exiftoolPath', width_in_chars = 26 },
        f:push_button {
          title = T('browse'),
          action = function()
            LrTasks.startAsyncTask(function()
              local r = LrDialogs.runOpenPanel {
                title = T('exiftool_pick'),
                canChooseFiles = true,
                canChooseDirectories = false,
                allowsMultipleSelection = false,
              }
              if r and r[1] then props.exiftoolPath = r[1] end
            end)
          end,
        },
      }),
      row('', f:static_text { title = T('exiftool_hint') }),
      row('', f:checkbox { title = T('log_checkbox'), value = bind 'debugLog' }),
      f:row {
        spacing = f:control_spacing(),
        f:push_button {
          title = T('show_log'),
          action = function()
            local p = Log.path()
            if p and LrFileUtils.exists(p) then
              LrShell.revealInShell(p)
            else
              LrDialogs.message('GeoTagger', T('no_log_yet', tostring(p)), 'info')
            end
          end,
        },
        f:push_button {
          title = T('clear_cache'),
          action = function()
            local ok = LrDialogs.confirm(T('clear_confirm_title'), T('clear_confirm'), T('clear_verb'), T('cancel'))
            if ok == 'ok' then
              Cache.clear()
              LrDialogs.message('GeoTagger', T('cleared'), 'info')
            end
          end,
        },
      },
    }

    local result = LrDialogs.presentModalDialog {
      title = T('settings_title'),
      contents = contents,
      actionVerb = T('save'),
    }
    if result == 'ok' then
      for _, k in ipairs(GLOBAL_KEYS) do prefs[k] = props[k] end
      Direction.resetExiftoolCache()
      return true
    end
    return false
  end)
end

return Settings
