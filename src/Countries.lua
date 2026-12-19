-- Országlista (ISO 3166-1 alpha-2), angol és magyar névvel. Generált fájl; a nevek a gyakori köznyelvi alakok.
local Countries = {}

local DATA = {
  { 'AD', 'Andorra', 'Andorra' },
  { 'AE', 'United Arab Emirates', 'Egyesült Arab Emírségek' },
  { 'AF', 'Afghanistan', 'Afganisztán' },
  { 'AG', 'Antigua and Barbuda', 'Antigua és Barbuda' },
  { 'AI', 'Anguilla', 'Anguilla' },
  { 'AL', 'Albania', 'Albánia' },
  { 'AM', 'Armenia', 'Örményország' },
  { 'AO', 'Angola', 'Angola' },
  { 'AQ', 'Antarctica', 'Antarktisz' },
  { 'AR', 'Argentina', 'Argentína' },
  { 'AS', 'American Samoa', 'Amerikai Szamoa' },
  { 'AT', 'Austria', 'Ausztria' },
  { 'AU', 'Australia', 'Ausztrália' },
  { 'AW', 'Aruba', 'Aruba' },
  { 'AX', 'Åland Islands', 'Åland-szigetek' },
  { 'AZ', 'Azerbaijan', 'Azerbajdzsán' },
  { 'BA', 'Bosnia and Herzegovina', 'Bosznia-Hercegovina' },
  { 'BB', 'Barbados', 'Barbados' },
  { 'BD', 'Bangladesh', 'Banglades' },
  { 'BE', 'Belgium', 'Belgium' },
  { 'BF', 'Burkina Faso', 'Burkina Faso' },
  { 'BG', 'Bulgaria', 'Bulgária' },
  { 'BH', 'Bahrain', 'Bahrein' },
  { 'BI', 'Burundi', 'Burundi' },
  { 'BJ', 'Benin', 'Benin' },
  { 'BL', 'Saint Barthélemy', 'Saint-Barthélemy' },
  { 'BM', 'Bermuda', 'Bermuda' },
  { 'BN', 'Brunei', 'Brunei' },
  { 'BO', 'Bolivia', 'Bolívia' },
  { 'BQ', 'Caribbean Netherlands', 'Karibi Hollandia' },
  { 'BR', 'Brazil', 'Brazília' },
  { 'BS', 'Bahamas', 'Bahama-szigetek' },
  { 'BT', 'Bhutan', 'Bhután' },
  { 'BV', 'Bouvet Island', 'Bouvet-sziget' },
  { 'BW', 'Botswana', 'Botswana' },
  { 'BY', 'Belarus', 'Fehéroroszország' },
  { 'BZ', 'Belize', 'Belize' },
  { 'CA', 'Canada', 'Kanada' },
  { 'CC', 'Cocos (Keeling) Islands', 'Kókusz-szigetek' },
  { 'CD', 'Democratic Republic of the Congo', 'Kongói Demokratikus Köztársaság' },
  { 'CF', 'Central African Republic', 'Közép-afrikai Köztársaság' },
  { 'CG', 'Congo', 'Kongó' },
  { 'CH', 'Switzerland', 'Svájc' },
  { 'CI', 'Côte d\'Ivoire', 'Elefántcsontpart' },
  { 'CK', 'Cook Islands', 'Cook-szigetek' },
  { 'CL', 'Chile', 'Chile' },
  { 'CM', 'Cameroon', 'Kamerun' },
  { 'CN', 'China', 'Kína' },
  { 'CO', 'Colombia', 'Kolumbia' },
  { 'CR', 'Costa Rica', 'Costa Rica' },
  { 'CU', 'Cuba', 'Kuba' },
  { 'CV', 'Cabo Verde', 'Zöld-foki Köztársaság' },
  { 'CW', 'Curaçao', 'Curaçao' },
  { 'CX', 'Christmas Island', 'Karácsony-sziget' },
  { 'CY', 'Cyprus', 'Ciprus' },
  { 'CZ', 'Czechia', 'Csehország' },
  { 'DE', 'Germany', 'Németország' },
  { 'DJ', 'Djibouti', 'Dzsibuti' },
  { 'DK', 'Denmark', 'Dánia' },
  { 'DM', 'Dominica', 'Dominikai Közösség' },
  { 'DO', 'Dominican Republic', 'Dominikai Köztársaság' },
  { 'DZ', 'Algeria', 'Algéria' },
  { 'EC', 'Ecuador', 'Ecuador' },
  { 'EE', 'Estonia', 'Észtország' },
  { 'EG', 'Egypt', 'Egyiptom' },
  { 'EH', 'Western Sahara', 'Nyugat-Szahara' },
  { 'ER', 'Eritrea', 'Eritrea' },
  { 'ES', 'Spain', 'Spanyolország' },
  { 'ET', 'Ethiopia', 'Etiópia' },
  { 'FI', 'Finland', 'Finnország' },
  { 'FJ', 'Fiji', 'Fidzsi-szigetek' },
  { 'FK', 'Falkland Islands', 'Falkland-szigetek' },
  { 'FM', 'Micronesia', 'Mikronézia' },
  { 'FO', 'Faroe Islands', 'Feröer' },
  { 'FR', 'France', 'Franciaország' },
  { 'GA', 'Gabon', 'Gabon' },
  { 'GB', 'United Kingdom', 'Egyesült Királyság' },
  { 'GD', 'Grenada', 'Grenada' },
  { 'GE', 'Georgia', 'Grúzia' },
  { 'GF', 'French Guiana', 'Francia Guyana' },
  { 'GG', 'Guernsey', 'Guernsey' },
  { 'GH', 'Ghana', 'Ghána' },
  { 'GI', 'Gibraltar', 'Gibraltár' },
  { 'GL', 'Greenland', 'Grönland' },
  { 'GM', 'Gambia', 'Gambia' },
  { 'GN', 'Guinea', 'Guinea' },
  { 'GP', 'Guadeloupe', 'Guadeloupe' },
  { 'GQ', 'Equatorial Guinea', 'Egyenlítői-Guinea' },
  { 'GR', 'Greece', 'Görögország' },
  { 'GS', 'South Georgia and the South Sandwich Islands', 'Déli-Georgia és Déli-Sandwich-szigetek' },
  { 'GT', 'Guatemala', 'Guatemala' },
  { 'GU', 'Guam', 'Guam' },
  { 'GW', 'Guinea-Bissau', 'Bissau-Guinea' },
  { 'GY', 'Guyana', 'Guyana' },
  { 'HK', 'Hong Kong', 'Hongkong' },
  { 'HM', 'Heard Island and McDonald Islands', 'Heard-sziget és McDonald-szigetek' },
  { 'HN', 'Honduras', 'Honduras' },
  { 'HR', 'Croatia', 'Horvátország' },
  { 'HT', 'Haiti', 'Haiti' },
  { 'HU', 'Hungary', 'Magyarország' },
  { 'ID', 'Indonesia', 'Indonézia' },
  { 'IE', 'Ireland', 'Írország' },
  { 'IL', 'Israel', 'Izrael' },
  { 'IM', 'Isle of Man', 'Man' },
  { 'IN', 'India', 'India' },
  { 'IO', 'British Indian Ocean Territory', 'Brit Indiai-óceáni Terület' },
  { 'IQ', 'Iraq', 'Irak' },
  { 'IR', 'Iran', 'Irán' },
  { 'IS', 'Iceland', 'Izland' },
  { 'IT', 'Italy', 'Olaszország' },
  { 'JE', 'Jersey', 'Jersey' },
  { 'JM', 'Jamaica', 'Jamaica' },
  { 'JO', 'Jordan', 'Jordánia' },
  { 'JP', 'Japan', 'Japán' },
  { 'KE', 'Kenya', 'Kenya' },
  { 'KG', 'Kyrgyzstan', 'Kirgizisztán' },
  { 'KH', 'Cambodia', 'Kambodzsa' },
  { 'KI', 'Kiribati', 'Kiribati' },
  { 'KM', 'Comoros', 'Comore-szigetek' },
  { 'KN', 'Saint Kitts and Nevis', 'Saint Kitts és Nevis' },
  { 'KP', 'North Korea', 'Észak-Korea' },
  { 'KR', 'South Korea', 'Dél-Korea' },
  { 'KW', 'Kuwait', 'Kuvait' },
  { 'KY', 'Cayman Islands', 'Kajmán-szigetek' },
  { 'KZ', 'Kazakhstan', 'Kazahsztán' },
  { 'LA', 'Laos', 'Laosz' },
  { 'LB', 'Lebanon', 'Libanon' },
  { 'LC', 'Saint Lucia', 'Saint Lucia' },
  { 'LI', 'Liechtenstein', 'Liechtenstein' },
  { 'LK', 'Sri Lanka', 'Srí Lanka' },
  { 'LR', 'Liberia', 'Libéria' },
  { 'LS', 'Lesotho', 'Lesotho' },
  { 'LT', 'Lithuania', 'Litvánia' },
  { 'LU', 'Luxembourg', 'Luxemburg' },
  { 'LV', 'Latvia', 'Lettország' },
  { 'LY', 'Libya', 'Líbia' },
  { 'MA', 'Morocco', 'Marokkó' },
  { 'MC', 'Monaco', 'Monaco' },
  { 'MD', 'Moldova', 'Moldova' },
  { 'ME', 'Montenegro', 'Montenegró' },
  { 'MF', 'Saint Martin', 'Saint-Martin' },
  { 'MG', 'Madagascar', 'Madagaszkár' },
  { 'MH', 'Marshall Islands', 'Marshall-szigetek' },
  { 'MK', 'North Macedonia', 'Észak-Macedónia' },
  { 'ML', 'Mali', 'Mali' },
  { 'MM', 'Myanmar', 'Mianmar' },
  { 'MN', 'Mongolia', 'Mongólia' },
  { 'MO', 'Macao', 'Makaó' },
  { 'MP', 'Northern Mariana Islands', 'Északi-Mariana-szigetek' },
  { 'MQ', 'Martinique', 'Martinique' },
  { 'MR', 'Mauritania', 'Mauritánia' },
  { 'MS', 'Montserrat', 'Montserrat' },
  { 'MT', 'Malta', 'Málta' },
  { 'MU', 'Mauritius', 'Mauritius' },
  { 'MV', 'Maldives', 'Maldív-szigetek' },
  { 'MW', 'Malawi', 'Malawi' },
  { 'MX', 'Mexico', 'Mexikó' },
  { 'MY', 'Malaysia', 'Malajzia' },
  { 'MZ', 'Mozambique', 'Mozambik' },
  { 'NA', 'Namibia', 'Namíbia' },
  { 'NC', 'New Caledonia', 'Új-Kaledónia' },
  { 'NE', 'Niger', 'Niger' },
  { 'NF', 'Norfolk Island', 'Norfolk-sziget' },
  { 'NG', 'Nigeria', 'Nigéria' },
  { 'NI', 'Nicaragua', 'Nicaragua' },
  { 'NL', 'Netherlands', 'Hollandia' },
  { 'NO', 'Norway', 'Norvégia' },
  { 'NP', 'Nepal', 'Nepál' },
  { 'NR', 'Nauru', 'Nauru' },
  { 'NU', 'Niue', 'Niue' },
  { 'NZ', 'New Zealand', 'Új-Zéland' },
  { 'OM', 'Oman', 'Omán' },
  { 'PA', 'Panama', 'Panama' },
  { 'PE', 'Peru', 'Peru' },
  { 'PF', 'French Polynesia', 'Francia Polinézia' },
  { 'PG', 'Papua New Guinea', 'Pápua Új-Guinea' },
  { 'PH', 'Philippines', 'Fülöp-szigetek' },
  { 'PK', 'Pakistan', 'Pakisztán' },
  { 'PL', 'Poland', 'Lengyelország' },
  { 'PM', 'Saint Pierre and Miquelon', 'Saint-Pierre és Miquelon' },
  { 'PN', 'Pitcairn', 'Pitcairn-szigetek' },
  { 'PR', 'Puerto Rico', 'Puerto Rico' },
  { 'PS', 'Palestine', 'Palesztina' },
  { 'PT', 'Portugal', 'Portugália' },
  { 'PW', 'Palau', 'Palau' },
  { 'PY', 'Paraguay', 'Paraguay' },
  { 'QA', 'Qatar', 'Katar' },
  { 'RE', 'Réunion', 'Réunion' },
  { 'RO', 'Romania', 'Románia' },
  { 'RS', 'Serbia', 'Szerbia' },
  { 'RU', 'Russia', 'Oroszország' },
  { 'RW', 'Rwanda', 'Ruanda' },
  { 'SA', 'Saudi Arabia', 'Szaúd-Arábia' },
  { 'SB', 'Solomon Islands', 'Salamon-szigetek' },
  { 'SC', 'Seychelles', 'Seychelle-szigetek' },
  { 'SD', 'Sudan', 'Szudán' },
  { 'SE', 'Sweden', 'Svédország' },
  { 'SG', 'Singapore', 'Szingapúr' },
  { 'SH', 'Saint Helena, Ascension and Tristan da Cunha', 'Szent Ilona, Ascension és Tristan da Cunha' },
  { 'SI', 'Slovenia', 'Szlovénia' },
  { 'SJ', 'Svalbard and Jan Mayen', 'Svalbard és Jan Mayen' },
  { 'SK', 'Slovakia', 'Szlovákia' },
  { 'SL', 'Sierra Leone', 'Sierra Leone' },
  { 'SM', 'San Marino', 'San Marino' },
  { 'SN', 'Senegal', 'Szenegál' },
  { 'SO', 'Somalia', 'Szomália' },
  { 'SR', 'Suriname', 'Suriname' },
  { 'SS', 'South Sudan', 'Dél-Szudán' },
  { 'ST', 'Sao Tome and Principe', 'São Tomé és Príncipe' },
  { 'SV', 'El Salvador', 'El Salvador' },
  { 'SX', 'Sint Maarten', 'Sint Maarten' },
  { 'SY', 'Syria', 'Szíria' },
  { 'SZ', 'Eswatini', 'Szváziföld' },
  { 'TC', 'Turks and Caicos Islands', 'Turks- és Caicos-szigetek' },
  { 'TD', 'Chad', 'Csád' },
  { 'TF', 'French Southern Territories', 'Francia déli területek' },
  { 'TG', 'Togo', 'Togo' },
  { 'TH', 'Thailand', 'Thaiföld' },
  { 'TJ', 'Tajikistan', 'Tádzsikisztán' },
  { 'TK', 'Tokelau', 'Tokelau-szigetek' },
  { 'TL', 'Timor-Leste', 'Kelet-Timor' },
  { 'TM', 'Turkmenistan', 'Türkmenisztán' },
  { 'TN', 'Tunisia', 'Tunézia' },
  { 'TO', 'Tonga', 'Tonga' },
  { 'TR', 'Türkiye', 'Törökország' },
  { 'TT', 'Trinidad and Tobago', 'Trinidad és Tobago' },
  { 'TV', 'Tuvalu', 'Tuvalu' },
  { 'TW', 'Taiwan', 'Tajvan' },
  { 'TZ', 'Tanzania', 'Tanzánia' },
  { 'UA', 'Ukraine', 'Ukrajna' },
  { 'UG', 'Uganda', 'Uganda' },
  { 'UM', 'U.S. Minor Outlying Islands', 'Amerikai Csendes-óceáni kisebb szigetek' },
  { 'US', 'United States', 'Egyesült Államok' },
  { 'UY', 'Uruguay', 'Uruguay' },
  { 'UZ', 'Uzbekistan', 'Üzbegisztán' },
  { 'VA', 'Vatican City', 'Vatikán' },
  { 'VC', 'Saint Vincent and the Grenadines', 'Saint Vincent és a Grenadine-szigetek' },
  { 'VE', 'Venezuela', 'Venezuela' },
  { 'VG', 'British Virgin Islands', 'Brit Virgin-szigetek' },
  { 'VI', 'U.S. Virgin Islands', 'Amerikai Virgin-szigetek' },
  { 'VN', 'Vietnam', 'Vietnám' },
  { 'VU', 'Vanuatu', 'Vanuatu' },
  { 'WF', 'Wallis and Futuna', 'Wallis és Futuna' },
  { 'WS', 'Samoa', 'Szamoa' },
  { 'XK', 'Kosovo', 'Koszovó' },
  { 'YE', 'Yemen', 'Jemen' },
  { 'YT', 'Mayotte', 'Mayotte' },
  { 'ZA', 'South Africa', 'Dél-afrikai Köztársaság' },
  { 'ZM', 'Zambia', 'Zambia' },
  { 'ZW', 'Zimbabwe', 'Zimbabwe' },
}

local function fold(s)
  return (tostring(s or ''):lower():gsub('^%s+', ''):gsub('%s+$', ''))
end

local sorted = {}   -- lang -> { {code=, name=}, ... } névsorban
local byCode = {}   -- 'HU' -> { en=, hu= }
local byName = {}   -- kisbetűs név (en/hu) -> kód

for _, r in ipairs(DATA) do
  byCode[r[1]] = { en = r[2], hu = r[3] }
  byName[fold(r[2])] = r[1]
  byName[fold(r[3])] = r[1]
end

-- Rendezési sorrend: az ékezetes betűk az alapbetűjük helyére kerülnek
local ACC = { ['á']='a', ['é']='e', ['í']='i', ['ó']='o', ['ö']='o', ['ő']='o', ['ú']='u', ['ü']='u', ['ű']='u',
              ['ô']='o', ['ç']='c', ['å']='a', ['Å']='a', ['Ö']='o', ['Á']='a', ['É']='e', ['Ó']='o', ['Ü']='u', ['Ú']='u', ['Í']='i', ['Ő']='o', ['Ű']='u', ['ü']='u', ['ã']='a' }
local function sortKey(s)
  s = s:lower()
  s = s:gsub('[\195-\197][\128-\191]', function(ch) return ACC[ch] or ch end)
  return s
end

local function build(lang)
  local l = {}
  for code, n in pairs(byCode) do l[#l + 1] = { code = code, name = n[lang], k = sortKey(n[lang]) } end
  table.sort(l, function(a, b) if a.k == b.k then return a.code < b.code end return a.k < b.k end)
  return l
end
sorted.en = build('en')
sorted.hu = build('hu')

local function langOf(lang) return lang == 'hu' and 'hu' or 'en' end

-- Névsorba rendezett nevek (combo_box items): { 'Afghanistan', ... }
function Countries.names(lang)
  local out = {}
  for i, r in ipairs(sorted[langOf(lang)]) do out[i] = r.name end
  return out
end

-- Név (bármelyik nyelven, kis/nagybetű mindegy) -> ISO kód, vagy nil
function Countries.codeOf(name)
  return byName[fold(name)]
end

-- Kód -> név az adott nyelven, vagy nil
function Countries.nameOf(code, lang)
  local n = byCode[tostring(code or ''):upper()]
  return n and n[langOf(lang)] or nil
end

function Countries.isCode(code)
  return byCode[tostring(code or ''):upper()] ~= nil
end

return Countries
