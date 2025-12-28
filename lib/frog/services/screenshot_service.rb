# frozen_string_literal: true

# screenshot_service.rb
#
# Copyright 2022-2025 Andrey Maksimov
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
require_relative 'telemetry'

begin
  require 'rtesseract'
rescue LoadError
  # RTesseract is optional, fallback to CLI
end

begin
  require 'zbar'
rescue LoadError
  # ZBar is optional
end

module Frog
  module Services
    class ScreenshotService < GLib::Object
      type_register

      define_signal('error', GLib::Type['void'], String)
      define_signal('decoded', GLib::Type['void'], String, TrueClass)

      def initialize
        super()
        @cancellable = Gio::Cancellable.new
        @cancellable.signal_connect('cancelled') { capture_cancelled }
        @portal = Xdp::Portal.new
      end

      def capture(lang, copy = false)
        Services.telemetry.capture('screenshot capture', { 'language' => lang })

        @portal.take_screenshot(
          nil,
          Xdp::ScreenshotFlags::INTERACTIVE,
          @cancellable
        ) do |portal, result|
          take_screenshot_finish(portal, result, [lang, copy])
        end
      end

      def take_screenshot_finish(portal, result, user_data)
        lang, copy = user_data

        begin
          filename = portal.take_screenshot_finish(result)
          # Remove file:// from the path
          filename = filename.sub('file://', '')
          filename = GLib::Uri.unescape_string(filename)
          decode_image(lang, filename, copy, true)
        rescue StandardError => e
          signal_emit('error', _("Can't take a screenshot."))
        end
      end

      def decode_image(lang, file, copy = false, remove_source = false)
        # Check if file is a filepath and mark it for deletion
        if !file.is_a?(String) || !File.exist?(file)
          remove_source = false
        end

        extracted = nil
        begin
          # Try to find a QR code in the image
          extracted = decode_qr(file)

          # If no QR code found, try to recognize text
          unless extracted
            extracted = decode_text(file, lang)
          end
        rescue StandardError => e
          signal_emit('error', 'Failed to decode data.')
        ensure
          if remove_source && file.is_a?(String) && File.exist?(file)
            begin
              File.delete(file)
            rescue StandardError => e
              # Ignore deletion errors
            end
          end
        end

        if extracted && !extracted.empty?
          signal_emit('decoded', extracted, copy)
        else
          signal_emit('error', 'No text found.')
        end
      end

      private

      def decode_qr(file)
        return nil unless defined?(ZBar)

        processor = ZBar::Processor.new
        processor.parse_config('enable')

        image = ZBar::Image.from_jpeg(File.binread(file))
        processor.process(image)

        image.symbols.first&.data
      rescue StandardError
        nil
      end

      def decode_text(file, lang)
        if defined?(RTesseract)
          image = RTesseract.new(file, lang: lang)
          image.to_s.strip
        else
          # Fallback to CLI
          config = Config::TESSDATA_CONFIG
          result = `tesseract "#{file}" stdout -l #{lang} #{config} 2>/dev/null`
          result.strip
        end
      end

      def capture_cancelled
        Services.telemetry.capture('screenshot cancelled')
        signal_emit('error', 'Cancelled')
      end

      def _(text)
        text # TODO: Implement gettext
      end
    end
  end
end
