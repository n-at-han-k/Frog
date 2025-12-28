# frozen_string_literal: true

# language_item.rb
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

module Frog
  module Types
    class LanguageItem < GLib::Object
      type_register

      install_property(GLib::Param::String.new(
        'title',
        'title',
        'Language title',
        '',
        GLib::Param::READWRITE
      ))

      install_property(GLib::Param::String.new(
        'code',
        'code',
        'Language code',
        '',
        GLib::Param::READWRITE
      ))

      install_property(GLib::Param::Boolean.new(
        'selected',
        'selected',
        'Is selected',
        false,
        GLib::Param::READWRITE
      ))

      attr_accessor :title, :code, :selected

      def initialize(code:, title:, selected: false)
        super()
        @title = title
        @code = code
        @selected = selected
      end

      def to_s
        "<LanguageItem: #{@title}, #{@code}>"
      end
    end
  end
end
