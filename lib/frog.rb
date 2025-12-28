# frozen_string_literal: true

# frog.rb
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

# Load GTK4 and Adwaita bindings
require 'gtk4'
require 'adw'
require 'gio2'
require 'gdk_pixbuf2'

begin
  require 'gst'
rescue LoadError
  # GStreamer is optional
end

begin
  require 'notify'
rescue LoadError
  # Libnotify is optional
  module Notify
    def self.init(_app_name); end

    class Notification
      def initialize(summary:, body:); end
      def set_icon_from_pixbuf(_icon); end
      def show; end
    end
  end
end

begin
  require 'xdp'
rescue LoadError
  # Libportal is optional
  module Xdp
    class Portal
      def take_screenshot(*args); end
      def take_screenshot_finish(*args); end
    end

    module ScreenshotFlags
      INTERACTIVE = 1
    end
  end
end

# Load the Frog module
require_relative 'frog/config'
require_relative 'frog/settings'
require_relative 'frog/gobject_worker'
require_relative 'frog/language_manager'

require_relative 'frog/types/download_state'
require_relative 'frog/types/language_item'

require_relative 'frog/services/telemetry'
require_relative 'frog/services/clipboard_service'
require_relative 'frog/services/screenshot_service'
require_relative 'frog/services/share_service'
require_relative 'frog/services/tts'

require_relative 'frog/widgets/list_menu_row'
require_relative 'frog/widgets/share_row'
require_relative 'frog/widgets/language_popover_row'
require_relative 'frog/widgets/language_popover'
require_relative 'frog/widgets/language_row'
require_relative 'frog/widgets/welcome_page'
require_relative 'frog/widgets/extracted_page'
require_relative 'frog/widgets/preferences_general_page'
require_relative 'frog/widgets/preferences_languages_page'
require_relative 'frog/widgets/preferences_dialog'

require_relative 'frog/window'
require_relative 'frog/main'

module Frog
  VERSION = '1.6.0'
end
