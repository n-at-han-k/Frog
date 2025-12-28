# frozen_string_literal: true

# main.rb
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

require 'date'
require_relative 'config'
require_relative 'settings'
require_relative 'language_manager'
require_relative 'services/clipboard_service'
require_relative 'services/screenshot_service'
require_relative 'services/telemetry'
require_relative 'window'

begin
  require 'nanoid'
rescue LoadError
  # Fallback nanoid implementation
  module Nanoid
    def self.generate(size: 21)
      chars = ('a'..'z').to_a + ('A'..'Z').to_a + ('0'..'9').to_a + %w[_ -]
      Array.new(size) { chars.sample }.join
    end
  end
end

module Frog
  class FrogApplication < Adw::Application
    type_register

    attr_accessor :settings, :installation_id, :version

    def initialize(version: nil)
      super(application_id: Config::APP_ID, flags: Gio::ApplicationFlags::HANDLES_COMMAND_LINE)

      @backend = nil
      @version = version

      # Init GSettings
      @settings = Settings.create

      Services.telemetry.set_is_active(@settings.get_boolean('telemetry'))
      ensure_installation_id

      add_main_option(
        'extract_to_clipboard',
        'e'.ord,
        GLib::OptionFlags::NONE,
        GLib::OptionArg::NONE,
        'Extract directly into the clipboard',
        nil
      )

      # Initialize tesseract data files storage
      LanguageManager.init_tessdata

      # Initialize libnotify
      Notify.init('Frog')
    end

    def do_startup
      super

      @backend = Services::ScreenshotService.new
      @backend.signal_connect('decoded') { |_, text, copy| self.class.on_decoded(text, copy) }

      action = Gio::SimpleAction.new('show_uri', GLib::VariantType.new('s'))
      action.signal_connect('activate') { |_, param| on_show_uri(param) }
      add_action(action)

      create_action('get_screenshot', ['<primary>g']) { get_screenshot }
      create_action('get_screenshot_and_copy', ['<primary><shift>g']) { get_screenshot_and_copy }
      create_action('copy_to_clipboard', ['<primary>c']) { on_copy_to_clipboard }
      create_action('open_image', ['<primary>o']) { open_image }
      create_action('paste_from_clipboard', ['<primary>v']) { on_paste_from_clipboard }
      create_action('listen', ['<primary>l']) { on_listen }
      create_action('listen_cancel', ['<primary><ctrl>l']) { on_listen_cancel }
      create_action('shortcuts', ['<primary>question']) { on_shortcuts }

      create_action('quit', ['<primary>q', '<primary>w']) { quit }
      create_action('about') { on_about }
      create_action('preferences', ['<primary>comma']) { on_preferences }
      create_action('github_star') { on_github_star }

      @settings.signal_connect('changed') { |settings, key| on_settings_changed(settings, key) }
    end

    def do_activate
      win = active_window
      unless win
        win = FrogWindow.new(application: self)
      end
      win.present
    end

    def do_command_line(command_line)
      options = command_line.options_dict.end.unpack

      if options.key?('extract_to_clipboard')
        @backend.capture(@settings.get_string('active-language'), true)
        return 1
      end

      activate
      0
    end

    def ensure_installation_id
      @installation_id = @settings.get_string('installation-id')
      unless @installation_id && !@installation_id.empty?
        @installation_id = Nanoid.generate
        @settings.set_string('installation-id', @installation_id)
        Services.telemetry.set_installation_id(@installation_id)
        Services.telemetry.capture('new Installation ID generated')
      end

      Services.telemetry.set_installation_id(@installation_id)
    end

    def on_settings_changed(settings, key)
      if key == 'telemetry'
        value = settings.get_boolean(key)
        Services.telemetry.capture(value ? 'telemetry activated' : 'telemetry deactivated')
        Services.telemetry.set_is_active(value)
      end
    end

    def on_preferences
      Services.telemetry.capture('preferences activated')
      active_window.show_preferences
    end

    def on_github_star
      Services.telemetry.capture('star github activated')
      launcher = Gtk::UriLauncher.new
      launcher.uri = 'https://github.com/TenderOwl/Frog'
      launcher.launch
    end

    def on_about
      Services.telemetry.capture('about activated')

      about_window = Adw::AboutDialog.new(
        application_name: 'Frog',
        application_icon: Config::APP_ID,
        version: @version,
        copyright: "© #{Date.today.year} Tender Owl",
        website: 'https://getfrog.app',
        issue_url: 'https://github.com/TenderOwl/Frog/issues/new',
        license_type: Gtk::License::MIT_X11,
        developer_name: 'TenderOwl Team',
        developers: ['Andrey Maksimov'],
        release_notes: <<~NOTES
          <p>Frog has been updated to version 1.6.0! This release includes a number of improvements and bug fixes. Thank you for your continued support!</p>
          <ul>
            <li>Improved user interface.</li>
            <li>Translations available in Belarusian, Occidental and Tamil.</li>
            <li>Better performance and stability.</li>
          </ul>
          <p>We hope you enjoy our work!</p>
        NOTES
      )
      about_window.present(active_window)
    end

    def on_shortcuts
      Services.telemetry.capture('shortcuts activated')
      builder = Gtk::Builder.new
      builder.add_from_resource("#{Config::RESOURCE_PREFIX}/ui/shortcuts.ui")
      shortcuts = builder['shortcuts']
      shortcuts.transient_for = active_window
      shortcuts.present
    end

    def on_copy_to_clipboard
      Services.telemetry.capture('copy_to_clipboard activated')
      active_window.on_copy_to_clipboard(self)
    end

    def on_show_uri(param)
      Services.telemetry.capture('show_uri activated')
      Gtk.show_uri(nil, param.string, Gdk::CURRENT_TIME)
    end

    def get_screenshot
      Services.telemetry.capture('screenshot activated')
      active_window.get_screenshot
    end

    def get_screenshot_and_copy
      Services.telemetry.capture('screenshot_and_copy activated')
      active_window.get_screenshot(copy: true)
    end

    def open_image
      Services.telemetry.capture('open_image activated')
      active_window.open_image
    end

    def on_paste_from_clipboard
      Services.telemetry.capture('paste_from_clipboard activated')
      active_window.on_paste_from_clipboard(self)
    end

    def self.on_decoded(text, copy)
      icon = GdkPixbuf::Pixbuf.new_from_resource_at_scale(
        "#{Config::RESOURCE_PREFIX}/icons/#{Config::APP_ID}.svg",
        128, 128, true
      )

      unless text && !text.empty?
        notification = Notify::Notification.new(
          summary: 'Frog',
          body: 'No text found. Try to grab another region.'
        )
        notification.set_icon_from_pixbuf(icon)
        notification.show
      end

      if copy
        Services.clipboard_service.set(text)

        notification = Notify::Notification.new(
          summary: 'Frog',
          body: 'Text extracted. You can paste it with Ctrl+V'
        )
        notification.set_icon_from_pixbuf(icon)
        notification.show
      end
    end

    def on_listen
      active_window.on_listen
    end

    def on_listen_cancel
      active_window.on_listen_cancel
    end

    def create_action(name, shortcuts = nil, &callback)
      action = Gio::SimpleAction.new(name, nil)
      action.signal_connect('activate') { callback.call }
      add_action(action)
      set_accels_for_action("app.#{name}", shortcuts) if shortcuts
    end
  end

  def self.main(version)
    app = FrogApplication.new(version: version)
    app.run(ARGV)
  end
end
