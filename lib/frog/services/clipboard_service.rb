# frozen_string_literal: true

# clipboard_service.rb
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

require_relative 'telemetry'

module Frog
  module Services
    class ClipboardService < GLib::Object
      type_register

      define_signal('paste_from_clipboard', GLib::Type['void'], Gdk::Texture)
      define_signal('error', GLib::Type['void'], String)

      def initialize
        super()
        @clipboard = Gdk::Display.default.clipboard
      end

      def set(value)
        @clipboard.set(value)
        Services.telemetry.capture('clipboard set')
      end

      def read_texture
        Services.telemetry.capture('clipboard read texture')
        @clipboard.read_texture_async(nil) do |_clipboard, result|
          begin
            texture = @clipboard.read_texture_finish(result)
            if texture
              signal_emit('paste_from_clipboard', texture)
            else
              signal_emit('error', _('No image in clipboard'))
            end
          rescue StandardError => e
            signal_emit('error', _('No image in clipboard'))
          end
        end
      end

      private

      def _(text)
        text # TODO: Implement gettext
      end
    end

    # Singleton instance
    def self.clipboard_service
      @clipboard_service ||= ClipboardService.new
    end
  end
end
