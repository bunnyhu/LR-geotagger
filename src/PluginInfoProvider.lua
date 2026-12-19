local LrView = import 'LrView'
local LrShell = import 'LrShell'
local LrFileUtils = import 'LrFileUtils'
local LrDialogs = import 'LrDialogs'
local LrHttp = import 'LrHttp'
local LrColor = import 'LrColor'
local LrPathUtils = import 'LrPathUtils'

local Config = require 'Config'
local Cache = require 'Cache'
local Log = require 'Log'
local GoogleQuota = require 'GoogleQuota'
local T = require('I18n').t

local bind = LrView.bind

local function getVersion()
  local ok, info = pcall(function()
    return dofile(LrPathUtils.child(_PLUGIN.path, 'Info.lua'))
  end)
  if ok and info and info.VERSION then
    local v = info.VERSION
    return string.format('%d.%d.%d (build %d)', v.major or 1, v.minor or 0, v.revision or 0, v.build or 0)
  end
  return '1.0.0'
end

local function loadIntoProps(props)
  local cfg = Config.get()
  props.uiLanguage = cfg.uiLanguage or 'en'
  props.contactEmail = cfg.contactEmail or ''
  props.googleApiKey = cfg.googleApiKey or ''
  GoogleQuota.refresh()
  props.googleQuota = cfg.googleQuota
  props.googleUsed = cfg.googleUsed
  props.googleReserve = cfg.googleReserve
  props.googleWarnAt = cfg.googleWarnAt
  props.exiftoolPath = cfg.exiftoolPath or ''
  props.debugLog = cfg.debugLog and true or false
end

local function saveFromProps(props)
  local cfg = Config.get()
  cfg.uiLanguage = (props.uiLanguage == 'hu') and 'hu' or 'en'
  cfg.contactEmail = props.contactEmail or ''
  cfg.googleApiKey = props.googleApiKey or ''
  cfg.googleQuota = tonumber(props.googleQuota) or cfg.googleQuota
  cfg.googleUsed = tonumber(props.googleUsed) or cfg.googleUsed
  cfg.googleReserve = tonumber(props.googleReserve) or cfg.googleReserve
  cfg.googleWarnAt = tonumber(props.googleWarnAt) or cfg.googleWarnAt
  cfg.exiftoolPath = props.exiftoolPath or ''
  cfg.debugLog = props.debugLog and true or false
  Log.setEnabled(cfg.debugLog)
end

return {
  startDialog = function(propertyTable)
    loadIntoProps(propertyTable)
  end,

  endDialog = function(propertyTable)
    saveFromProps(propertyTable)
  end,

  sectionsForTopOfDialog = function(f, propertyTable)
    loadIntoProps(propertyTable)
    return {
      {
        title = T('section_title'),
        bind_to_object = propertyTable,
        synopsis = bind {
          key = 'debugLog',
          transform = function(v)
            return v and T('syn_log_on') or T('syn_log_off')
          end,
        },

        f:row {
          spacing = f:control_spacing(),
          f:static_text {
            -- Kétnyelvű címke, hogy a nyelv akkor is átállítható legyen, ha a felület érthetetlen
            title = 'Interface language / Felület nyelve:',
            alignment = 'right',
            width = LrView.share 'gt_label',
          },
          f:popup_menu {
            items = {
              { title = 'English', value = 'en' },
              { title = 'Magyar', value = 'hu' },
            },
            value = bind 'uiLanguage',
          },
          f:static_text {
            title = T('ui_language_note'),
            font = '<system/small>',
          },
        },

        f:row {
          spacing = f:control_spacing(),
          f:static_text {
            title = T('contact_email'),
            alignment = 'right',
            width = LrView.share 'gt_label',
          },
          f:edit_field {
            value = bind 'contactEmail',
            width_in_chars = 35,
          },
        },

        f:row {
          spacing = f:control_spacing(),
          f:static_text {
            title = T('google_key'),
            alignment = 'right',
            width = LrView.share 'gt_label',
          },
          f:edit_field {
            value = bind 'googleApiKey',
            width_in_chars = 35,
          },
        },

        f:row {
          spacing = f:control_spacing(),
          f:static_text { title = T('google_quota'), alignment = 'right', width = LrView.share 'gt_label' },
          f:edit_field { value = bind 'googleQuota', precision = 0, min = 0, max = 1000000, width_in_digits = 7 },
        },

        f:row {
          spacing = f:control_spacing(),
          f:static_text { title = T('google_used'), alignment = 'right', width = LrView.share 'gt_label' },
          f:edit_field { value = bind 'googleUsed', precision = 0, min = 0, max = 1000000, width_in_digits = 7 },
        },

        f:row {
          spacing = f:control_spacing(),
          f:static_text { title = T('google_reserve'), alignment = 'right', width = LrView.share 'gt_label' },
          f:edit_field { value = bind 'googleReserve', precision = 0, min = 0, max = 100000, width_in_digits = 7 },
        },

        f:row {
          spacing = f:control_spacing(),
          f:static_text { title = T('google_warn'), alignment = 'right', width = LrView.share 'gt_label' },
          f:edit_field { value = bind 'googleWarnAt', precision = 0, min = 0, max = 1000000, width_in_digits = 7 },
        },

        f:row {
          spacing = f:control_spacing(),
          f:static_text { title = '', width = LrView.share 'gt_label' },
          f:static_text { title = T('google_quota_hint'), font = '<system/small>', width_in_chars = 60, height_in_lines = 3 },
        },

        f:row {
          spacing = f:control_spacing(),
          f:static_text {
            title = T('exiftool_path'),
            alignment = 'right',
            width = LrView.share 'gt_label',
          },
          f:edit_field {
            value = bind 'exiftoolPath',
            width_in_chars = 28,
          },
          f:push_button {
            title = T('browse'),
            action = function()
              local picked = LrDialogs.runOpenPanel {
                title = T('exiftool_pick'),
                allowsMultipleSelection = false,
                canChooseDirectories = false,
                canChooseFiles = true,
              }
              if picked and picked[1] then
                propertyTable.exiftoolPath = picked[1]
              end
            end,
          },
        },

        f:row {
          spacing = f:control_spacing(),
          f:static_text {
            title = '',
            width = LrView.share 'gt_label',
          },
          f:checkbox {
            title = T('log_checkbox'),
            value = bind 'debugLog',
          },
        },

        f:row {
          spacing = f:control_spacing(),
          f:static_text {
            title = '',
            width = LrView.share 'gt_label',
          },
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
              local ok = LrDialogs.confirm(
                T('clear_confirm_title'),
                T('clear_confirm'),
                T('clear_verb'),
                T('cancel')
              )
              if ok == 'ok' then
                if Cache.clear() then
                  LrDialogs.message('GeoTagger', T('cleared'), 'info')
                else
                  LrDialogs.message('GeoTagger', 'Cache: could not delete the cache file, see the log.', 'critical')
                end
              end
            end,
          },
        },
        f:spacer { height = 6 },
        f:separator { fill_horizontal = 1 },
        f:row {
          f:static_text {
            title = T('made_by'),
            alignment = 'right',
            width = LrView.share 'gt_label',
          },
          f:static_text {
            title = 'https://szabokaroly.eu',
            font = '<system/small>',
            text_color = LrColor(0.2, 0.45, 0.85), -- link-szerű kék szín
            mouse_down = function()
              LrHttp.openUrlInBrowser('https://szabokaroly.eu')
            end,
          },
        },
      },
    }
  end,
}
