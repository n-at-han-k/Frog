# frozen_string_literal: true

# window.rb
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

require 'uri'
require 'stringio'
require_relative 'config'
require_relative 'gobject_worker'
require_relative 'services/clipboard_service'
require_relative 'services/screenshot_service'
require_relative 'services/share_service'
require_relative 'widgets/extracted_page'
require_relative 'widgets/list_menu_row'
require_relative 'widgets/preferences_dialog'
require_relative 'widgets/welcome_page'

module Frog
  class FrogWindow < Adw::ApplicationWindow
    type_register

    class << self
      def init
        set_template(resource: "#{Config::RESOURCE_PREFIX}/ui/window.ui")
        bind_template_child('toast_overlay')
        bind_template_child('split_view')
        bind_template_child('welcome_page')
        bind_template_child('extracted_page')
      end
    end

    attr_reader :delayed_state

    def initialize(**kwargs)
      super(**kwargs)

      @current_size = nil
      @open_file_dlg = nil
      @delayed_state = false
      @settings = Gtk::Application.default.settings

      Frog.language_manager.active_language = Frog.language_manager.get_language_item(
        @settings.get_string('active-language')
      )

      install_action('window.share', GLib::VariantType.new('s')) do |_win, _action, provider|
        on_share(provider)
      end

      # Init drag-n-drop controller
      drop_target = Gtk::DropTarget.new(Gdk::FileList, Gdk::DragAction::COPY)
      drop_target.signal_connect('drop') { |target, value, x, y| on_dnd_drop(value, x, y) }
      drop_target.signal_connect('enter') { |target, x, y| on_dnd_enter(x, y) }
      drop_target.signal_connect('leave') { on_dnd_leave }
      split_view_widget.add_controller(drop_target)

      # Setup application
      self.default_width = @settings.get_int('window-width')
      self.default_height = @settings.get_int('window-height')

      # Initialize screenshot backend
      @backend = Services::ScreenshotService.new
      @backend.signal_connect('decoded') { |_, text, copy| on_shot_done(text, copy) }
      @backend.signal_connect('error') { |_, message| on_shot_error(message) }

      extracted_page_widget.signal_connect('go-back') { show_welcome_page }

      Services.clipboard_service.signal_connect('paste_from_clipboard') do |_, texture|
        on_paste_from_clipboard_done(texture)
      end
      Services.clipboard_service.signal_connect('error') { |_, error| display_error(error) }
    end

    def active_lang
      @settings.get_string('active-language')
    end

    def active_lang=(lang_code)
      @settings.set_string('active-language', lang_code)
    end

    def get_screenshot(copy: false)
      extracted_page_widget.listen_cancel
      lang = get_language
      hide
      @backend.capture(lang, copy)
    end

    def get_language
      self.active_lang = Frog.language_manager.active_language.code
      extra_lang = @settings.get_string('extra-language')
      "#{active_lang}+#{extra_lang}"
    end

    def on_shot_done(text, copy)
      is_url = uri_validator(text)

      begin
        extracted_page_widget.extracted_text = text

        if @settings.get_boolean('autocopy') || copy
          Services.clipboard_service.set(text)
          show_toast('Text copied to clipboard')
        end

        # If text is a URL we could show user Toast with suggestion to open it
        if is_url
          if @settings.get_boolean('autolinks')
            launcher = Gtk::UriLauncher.new(text)
            launcher.launch
            show_toast('QR-code URL opened', priority: Adw::ToastPriority::HIGH)
          else
            toast = Adw::Toast.new(
              title: 'QR-code contains URL.',
              button_label: 'Open',
              priority: Adw::ToastPriority::HIGH
            )
            toast.detailed_action_name = "app.show_uri(\"#{text}\")"
            toast_overlay_widget.add_toast(toast)
          end
        end

        split_view_widget.show_content = true
      rescue StandardError => e
        # Ignore errors
      ensure
        present
        welcome_page_widget.spinner.visible = false
      end
    end

    def on_shot_error(message)
      present
      welcome_page_widget.spinner.visible = false
      show_toast(message) if message
    end

    def open_image
      @open_file_dlg = Gtk::FileDialog.new

      file_filters = Gio::ListStore.new(Gtk::FileFilter)
      file_filter = Gtk::FileFilter.new
      file_filter.name = 'Supported image files'
      file_filter.add_mime_type('image/png')
      file_filter.add_mime_type('image/jpeg')
      file_filter.add_mime_type('image/jpg')
      file_filters.append(file_filter)

      @open_file_dlg.title = 'Open image to extract text'
      @open_file_dlg.filters = file_filters

      @open_file_dlg.open(self, nil) do |dialog, result|
        on_open_image(dialog, result)
      end
    end

    def on_open_image(dialog, result)
      begin
        item = dialog.open_finish(result)
        lang = get_language
        welcome_page_widget.spinner.visible = true
        GObjectWorker.call(
          ->(*args) { @backend.decode_image(*args) },
          [lang, item.path]
        )
      rescue GLib::Error => e
        # Ignore cancelled errors
      end
    end

    def on_paste_from_clipboard_done(texture)
      png_bytes = texture.save_to_png_bytes.data

      begin
        lang = get_language
        welcome_page_widget.spinner.visible = true
        GObjectWorker.call(
          ->(*args) { @backend.decode_image(*args) },
          [lang, StringIO.new(png_bytes)]
        )
      rescue GLib::Error => e
        # Ignore cancelled errors
      end
    end

    def on_paste_from_clipboard(_sender)
      Services.clipboard_service.read_texture
    end

    def on_listen
      return unless split_view_widget.show_content?
      extracted_page_widget.listen
    end

    def on_listen_cancel
      extracted_page_widget.listen_cancel
    end

    def display_error(error)
      message = error.is_a?(String) ? error : error.to_s.split(':').last
      show_toast(message)
    end

    def on_dnd_enter(x, y)
      add_css_class('drop_hover')
      Gdk::DragAction::COPY
    end

    def on_dnd_leave
      remove_css_class('drop_hover')
    end

    def on_dnd_drop(value, x, y)
      files = value.files
      return unless files && !files.empty?

      item = files.first
      mimetype, = MIME::Types.type_for(item.path).first
      mimetype = mimetype&.content_type

      return show_toast('Only images can be processed that way.') unless mimetype&.start_with?('image')

      lang = get_language
      welcome_page_widget.spinner.visible = true
      GObjectWorker.call(
        ->(*args) { @backend.decode_image(*args) },
        [lang, item.path]
      )
    end

    def do_close_request
      @current_size = default_size
      @settings.set_int('window-width', @current_size[0])
      @settings.set_int('window-height', @current_size[1])
      @settings.sync
      @delayed_state = false
      false
    end

    def on_copy_to_clipboard(_sender)
      text = extracted_page_widget.extracted_text
      Services.clipboard_service.set(text)
      show_toast('Text copied')
    end

    def show_preferences
      dialog = Widgets::PreferencesDialog.new
      dialog.present(self)
    end

    def show_welcome_page
      split_view_widget.show_content = false
      extracted_page_widget.listen_cancel
    end

    def on_share(provider)
      service = Services::ShareService.new
      provider_name = provider.string.downcase
      text = extracted_page_widget.extracted_text

      if Services::ShareService.providers.include?(provider_name) && text && !text.empty?
        service.share(provider_name, text)
      end
    end

    def show_toast(title, timeout: 2, priority: Adw::ToastPriority::NORMAL)
      toast_overlay_widget.add_toast(
        Adw::Toast.new(title: title, timeout: timeout, priority: priority)
      )
    end

    def uri_validator(link)
      uri = URI.parse(link)
      uri.scheme && uri.host
    rescue URI::InvalidURIError
      false
    end

    private

    def toast_overlay_widget
      @toast_overlay_widget ||= get_template_child(FrogWindow, 'toast_overlay')
    end

    def split_view_widget
      @split_view_widget ||= get_template_child(FrogWindow, 'split_view')
    end

    def welcome_page_widget
      @welcome_page_widget ||= get_template_child(FrogWindow, 'welcome_page')
    end

    def extracted_page_widget
      @extracted_page_widget ||= get_template_child(FrogWindow, 'extracted_page')
    end
  end
end
