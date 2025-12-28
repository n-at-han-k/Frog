# frozen_string_literal: true

# preferences_dialog.rb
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
require_relative '../services/telemetry'
require_relative 'preferences_general_page'
require_relative 'preferences_languages_page'

module Frog
  module Widgets
    class PreferencesDialog < Adw::PreferencesDialog
      type_register

      class << self
        def init
          set_template(resource: "#{Config::RESOURCE_PREFIX}/ui/preferences_dialog.ui")
          bind_template_child('general_page')
          bind_template_child('languages_page')
        end
      end

      def initialize
        super()

        signal_connect('show') { Services.telemetry.capture_page_view('preferences') }
      end

      private

      def general_page_widget
        @general_page_widget ||= get_template_child(PreferencesDialog, 'general_page')
      end

      def languages_page_widget
        @languages_page_widget ||= get_template_child(PreferencesDialog, 'languages_page')
      end
    end
  end
end
