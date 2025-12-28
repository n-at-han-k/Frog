# frozen_string_literal: true

# language_manager.rb
#
# Copyright 2021-2025 Andrey Maksimov
#
# Permission is hereby granted, free of charge, to any person obtaining
# a copy of this software and associated documentation files (the
# "Software"), to deal in the Software without restriction, including
# without limitation the rights to use, copy, modify, merge, publish,
# distribute, sublicense, and/or sell copies of the Software, and to
# permit persons to whom the Software is furnished to do so, subject to
# the following conditions:
#
# The above copyright notice and this permission notice shall be
# included in all copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
# EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
# MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
# NONINFRINGEMENT. IN NO EVENT SHALL THE X CONSORTIUM BE LIABLE FOR ANY
# CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
# TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
# SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

require 'fileutils'
require 'net/http'
require 'uri'
require_relative 'config'
require_relative 'gobject_worker'
require_relative 'types/download_state'
require_relative 'types/language_item'

module Frog
  class LanguageManager < GLib::Object
    type_register

    define_signal('added', GLib::Type['void'], String)
    define_signal('downloading', GLib::Type['void'], String, Integer)
    define_signal('downloaded', GLib::Type['void'], String)
    define_signal('removed', GLib::Type['void'], String)

    attr_accessor :active_language, :loading_languages

    # All available languages
    LANGUAGES = {
      'afr' => 'Afrikaans',
      'amh' => 'Amharic',
      'ara' => 'Arabic',
      'asm' => 'Assamese',
      'aze' => 'Azerbaijani',
      'aze_cyrl' => 'Azerbaijani - Cyrilic',
      'bel' => 'Belarusian',
      'ben' => 'Bengali',
      'bod' => 'Tibetan',
      'bos' => 'Bosnian',
      'bre' => 'Breton',
      'bul' => 'Bulgarian',
      'cat' => 'Catalan; Valencian',
      'ceb' => 'Cebuano',
      'ces' => 'Czech',
      'chi_sim' => 'Chinese - Simplified',
      'chi_tra' => 'Chinese - Traditional',
      'chr' => 'Cherokee',
      'cos' => 'Corsican',
      'cym' => 'Welsh',
      'dan' => 'Danish',
      'deu' => 'German',
      'dzo' => 'Dzongkha',
      'ell' => 'Greek, Modern (1453-)',
      'eng' => 'English',
      'enm' => 'English, Middle (1100-1500)',
      'epo' => 'Esperanto',
      'equ' => 'Math / equation detection module',
      'est' => 'Estonian',
      'eus' => 'Basque',
      'fao' => 'Faroese',
      'fas' => 'Persian',
      'fil' => 'Filipino (old - Tagalog)',
      'fin' => 'Finnish',
      'fra' => 'French',
      'frk' => 'German - Fraktur',
      'frm' => 'French, Middle (ca.1400-1600)',
      'fry' => 'Western Frisian',
      'gla' => 'Scottish Gaelic',
      'gle' => 'Irish',
      'glg' => 'Galician',
      'grc' => 'Greek, Ancient (to 1453) (contrib)',
      'guj' => 'Gujarati',
      'hat' => 'Haitian; Haitian Creole',
      'heb' => 'Hebrew',
      'hin' => 'Hindi',
      'hrv' => 'Croatian',
      'hun' => 'Hungarian',
      'hye' => 'Armenian',
      'iku' => 'Inuktitut',
      'ind' => 'Indonesian',
      'isl' => 'Icelandic',
      'ita' => 'Italian',
      'ita_old' => 'Italian - Old',
      'jav' => 'Javanese',
      'jpn' => 'Japanese',
      'jpn_vert' => 'Japanese (vertical)',
      'kan' => 'Kannada',
      'kat' => 'Georgian',
      'kat_old' => 'Georgian - Old',
      'kaz' => 'Kazakh',
      'khm' => 'Central Khmer',
      'kir' => 'Kirghiz; Kyrgyz',
      'kmr' => 'Kurmanji (Kurdish - Latin Script)',
      'kor' => 'Korean',
      'kor_vert' => 'Korean (vertical)',
      'lao' => 'Lao',
      'lat' => 'Latin',
      'lav' => 'Latvian',
      'lit' => 'Lithuanian',
      'ltz' => 'Luxembourgish',
      'mal' => 'Malayalam',
      'mar' => 'Marathi',
      'mkd' => 'Macedonian',
      'mlt' => 'Maltese',
      'mon' => 'Mongolian',
      'mri' => 'Maori',
      'msa' => 'Malay',
      'mya' => 'Burmese',
      'nep' => 'Nepali',
      'nld' => 'Dutch; Flemish',
      'nor' => 'Norwegian',
      'oci' => 'Occitan (post 1500)',
      'ori' => 'Oriya',
      'osd' => 'Orientation and script detection module',
      'pan' => 'Panjabi; Punjabi',
      'pol' => 'Polish',
      'por' => 'Portuguese',
      'pus' => 'Pushto; Pashto',
      'que' => 'Quechua',
      'ron' => 'Romanian; Moldavian; Moldovan',
      'rus' => 'Russian',
      'san' => 'Sanskrit',
      'sin' => 'Sinhala; Sinhalese',
      'slk' => 'Slovak',
      'slv' => 'Slovenian',
      'snd' => 'Sindhi',
      'spa' => 'Spanish; Castilian',
      'spa_old' => 'Spanish; Castilian - Old',
      'sqi' => 'Albanian',
      'srp' => 'Serbian',
      'srp_latn' => 'Serbian - Latin',
      'sun' => 'Sundanese',
      'swa' => 'Swahili',
      'swe' => 'Swedish',
      'syr' => 'Syriac',
      'tam' => 'Tamil',
      'tat' => 'Tatar',
      'tel' => 'Telugu',
      'tgk' => 'Tajik',
      'tha' => 'Thai',
      'tir' => 'Tigrinya',
      'ton' => 'Tonga',
      'tur' => 'Turkish',
      'uig' => 'Uighur; Uyghur',
      'ukr' => 'Ukrainian',
      'urd' => 'Urdu',
      'uzb' => 'Uzbek',
      'uzb_cyrl' => 'Uzbek - Cyrilic',
      'vie' => 'Vietnamese',
      'yid' => 'Yiddish',
      'yor' => 'Yoruba'
    }.freeze

    def initialize
      super()
      @active_language = Types::LanguageItem.new(code: 'eng', title: 'English')
      @loading_languages = {}
      @downloaded_codes = []
      @need_update_cache = true
    end

    def self.init_tessdata
      Config.ensure_tessdata_dir

      dest_path = File.join(Config::TESSDATA_DIR, 'eng.traineddata')
      source_path = '/app/share/appdata/eng.traineddata'

      return if File.exist?(dest_path)
      return unless File.exist?(source_path)

      FileUtils.cp(source_path, dest_path)
    end

    def available_codes
      LANGUAGES.keys.sort_by { |code| get_language(code) }
    end

    def available_languages
      LANGUAGES.values.sort
    end

    def get_language(code)
      LANGUAGES[code]
    end

    def get_language_item(code)
      Types::LanguageItem.new(code: code, title: get_language(code))
    end

    def get_language_code(language)
      LANGUAGES.key(language)
    end

    def downloaded_codes(force: false)
      if @need_update_cache || force
        @downloaded_codes = Dir.glob(File.join(Config::TESSDATA_DIR, '*.traineddata'))
                               .map { |f| File.basename(f, '.traineddata') }
        @need_update_cache = false
      end
      @downloaded_codes.sort_by { |code| get_language(code) || code }
    end

    def downloaded_languages(force: false)
      downloaded_codes(force: force)
        .select { |code| LANGUAGES.key?(code) }
        .map { |code| get_language(code) }
        .sort
    end

    def download(code)
      signal_emit('added', code)
      @loading_languages[code] = Types::DownloadState.new
      signal_emit('downloading', code, 1)

      GObjectWorker.call(
        method(:download_begin),
        [code],
        method(:download_done)
      )
    end

    def download_begin(code)
      tessfile = "#{code}.traineddata"
      tessfile_path = File.join(Config::TESSDATA_DIR, tessfile)

      # Try tessdata_best first
      begin
        download_file(Config::TESSDATA_BEST_URL + tessfile, tessfile_path, code)
        return code
      rescue StandardError
        # Try regular tessdata
        begin
          download_file(Config::TESSDATA_URL + tessfile, tessfile_path, code)
          return code
        rescue StandardError
          return nil
        end
      end
    end

    def download_file(url, dest_path, code)
      uri = URI.parse(url)
      Net::HTTP.start(uri.host, uri.port, use_ssl: true) do |http|
        request = Net::HTTP::Get.new(uri)
        http.request(request) do |response|
          raise "HTTP Error: #{response.code}" unless response.is_a?(Net::HTTPSuccess)

          total_size = response['content-length'].to_i
          downloaded = 0

          File.open(dest_path, 'wb') do |file|
            response.read_body do |chunk|
              file.write(chunk)
              downloaded += chunk.size
              progress = (downloaded.to_f / total_size * 100).to_i if total_size.positive?
              GLib::Idle.add do
                signal_emit('downloading', code, progress || 0)
                GLib::Source::REMOVE
              end
            end
          end
        end
      end
    end

    def download_done(code)
      @need_update_cache = true
      @loading_languages.delete(code) if code
      signal_emit('downloaded', code)
    end

    def remove_language(code)
      path = File.join(Config::TESSDATA_DIR, "#{code}.traineddata")
      File.delete(path) if File.exist?(path)
      @need_update_cache = true
      signal_emit('removed', code)
    end
  end

  # Singleton instance
  def self.language_manager
    @language_manager ||= LanguageManager.new
  end
end
