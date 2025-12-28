# frozen_string_literal: true

# tts.rb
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

require_relative '../config'

module Frog
  module Services
    class TTSService < GLib::Object
      type_register

      define_signal('speak', GLib::Type['void'], String)
      define_signal('stop', GLib::Type['void'], TrueClass)

      SPEECH_FILEPATH = File.join(Config::XDG_DATA_HOME, 'speech.mp3')

      attr_reader :player

      def initialize
        super()
        @tld = 'com'
        @player = nil
        Gst.init
      end

      def self.languages
        # Common TTS languages
        {
          'en' => 'English',
          'es' => 'Spanish',
          'fr' => 'French',
          'de' => 'German',
          'it' => 'Italian',
          'pt' => 'Portuguese',
          'ru' => 'Russian',
          'ja' => 'Japanese',
          'ko' => 'Korean',
          'zh' => 'Chinese'
        }
      end

      def generate(text, lang = 'eng')
        lang_code = lang[0, 2] # Get first 2 characters

        begin
          # Use gTTS via command line (since there's no direct Ruby binding)
          # Alternative: use espeak or Google Cloud TTS
          system("gtts-cli '#{text.gsub("'", "\\'")}' -l #{lang_code} -o #{SPEECH_FILEPATH} 2>/dev/null")

          if File.exist?(SPEECH_FILEPATH)
            signal_emit('speak', SPEECH_FILEPATH)
            SPEECH_FILEPATH
          else
            nil
          end
        rescue StandardError => e
          nil
        end
      end

      def play(speech_file)
        filepath = File.absolute_path(speech_file)

        @player = Gst::ElementFactory.make('playbin')
        @player.set_property('uri', "file://#{filepath}")
        @player.set_property('volume', 1.0)

        bus = @player.bus
        bus.add_signal_watch
        bus.signal_connect('message') do |_bus, message|
          on_gst_message(message)
        end

        @player.set_state(Gst::State::PLAYING)
      end

      def on_gst_message(message)
        case message.type
        when Gst::MessageType::EOS
          @player.set_state(Gst::State::NULL)
          signal_emit('stop', true)
        when Gst::MessageType::ERROR
          @player.set_state(Gst::State::NULL)
          signal_emit('stop', false)
        end
      end

      def stop_speaking
        @player&.set_state(Gst::State::PAUSED)
      end
    end

    # Singleton instance
    def self.tts_service
      @tts_service ||= TTSService.new
    end
  end
end
