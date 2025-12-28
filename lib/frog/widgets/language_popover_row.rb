# frozen_string_literal: true

# language_popover_row.rb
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
require_relative '../types/language_item'

module Frog
  module Widgets
    class LanguagePopoverRow < Gtk::ListBoxRow
      type_register

      class << self
        def init
          set_template(resource: "#{Config::RESOURCE_PREFIX}/ui/language_popover_row.ui")
          bind_template_child('title')
          bind_template_child('selection')
        end
      end

      attr_reader :lang

      def initialize(lang)
        super()
        @lang = lang

        title_label.label = @lang.title

        # Bind selected property to selection visibility
        @lang.bind_property(
          'selected',
          selection_image,
          'visible',
          GLib::BindingFlags::SYNC_CREATE
        )
      end

      private

      def title_label
        @title_label ||= get_template_child(LanguagePopoverRow, 'title')
      end

      def selection_image
        @selection_image ||= get_template_child(LanguagePopoverRow, 'selection')
      end
    end
  end
end
