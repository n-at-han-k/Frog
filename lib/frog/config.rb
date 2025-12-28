# frozen_string_literal: true

# config.rb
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

require 'fileutils'

module Frog
  module Config
    APP_ID = 'com.github.tenderowl.frog'
    RESOURCE_PREFIX = '/com/github/tenderowl/frog'

    # XDG Base Directory specification
    XDG_DATA_HOME = ENV['XDG_DATA_HOME'] || File.expand_path('~/.local/share')

    TESSDATA_URL = 'https://github.com/tesseract-ocr/tessdata/raw/main/'
    TESSDATA_BEST_URL = 'https://github.com/tesseract-ocr/tessdata_best/raw/main/'
    TESSDATA_DIR = File.join(XDG_DATA_HOME, 'tessdata')
    TESSDATA_CONFIG = "--tessdata-dir #{TESSDATA_DIR} --psm 0 --oem 1"

    def self.ensure_tessdata_dir
      FileUtils.mkdir_p(TESSDATA_DIR) unless Dir.exist?(TESSDATA_DIR)
    end
  end
end
