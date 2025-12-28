# frozen_string_literal: true

# preferences_general_page.rb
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

module Frog
  module Widgets
    class PreferencesGeneralPage < Adw::PreferencesPage
      type_register

      class << self
        def init
          set_template(resource: "#{Config::RESOURCE_PREFIX}/ui/preferences_general.ui")
          bind_template_child('extra_language_combo')
          bind_template_child('autocopy_switch')
          bind_template_child('autolinks_switch')
          bind_template_child('telemetry_switch')
        end
      end

      def initialize
        super()

        @settings = Gtk::Application.default.settings

        # Bind settings to switches
        @settings.bind('autocopy', autocopy_switch_widget, 'active', Gio::SettingsBindFlags::DEFAULT)
        @settings.bind('autolinks', autolinks_switch_widget, 'active', Gio::SettingsBindFlags::DEFAULT)
        @settings.bind('telemetry', telemetry_switch_widget, 'active', Gio::SettingsBindFlags::DEFAULT)

        # Fill extra language combo
        downloaded_langs = Frog.language_manager.downloaded_languages
        extra_language_combo_widget.model = Gtk::StringList.new(downloaded_langs)

        extra_language_index = downloaded_langs.index(
          Frog.language_manager.get_language(@settings.get_string('extra-language'))
        ) || 0
        extra_language_combo_widget.selected = extra_language_index

        extra_language_combo_widget.signal_connect('notify::selected-item') do |combo, _param|
          on_extra_language_changed(combo)
        end
      end

      def do_show
        Services.telemetry.capture_page_view('preferences_general')
      end

      private

      def on_extra_language_changed(combo_row)
        lang_name = combo_row.selected_item.string
        lang_code = Frog.language_manager.get_language_code(lang_name)
        @settings.set_string('extra-language', lang_code)
      end

      def extra_language_combo_widget
        @extra_language_combo_widget ||= get_template_child(PreferencesGeneralPage, 'extra_language_combo')
      end

      def autocopy_switch_widget
        @autocopy_switch_widget ||= get_template_child(PreferencesGeneralPage, 'autocopy_switch')
      end

      def autolinks_switch_widget
        @autolinks_switch_widget ||= get_template_child(PreferencesGeneralPage, 'autolinks_switch')
      end

      def telemetry_switch_widget
        @telemetry_switch_widget ||= get_template_child(PreferencesGeneralPage, 'telemetry_switch')
      end
    end
  end
end
