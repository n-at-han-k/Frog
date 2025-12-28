# frozen_string_literal: true

# gobject_worker.rb
#
# MIT License
#
# Copyright (c) 2020 Andrey Maksimov <meamka@ya.ru>
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.

require 'logger'

module Frog
  class GObjectWorker
    class << self
      def call(command, args = [], callback = nil, errorback = nil)
        errorback ||= method(:default_errorback)

        Thread.new do
          begin
            result = command.call(*args)
            if callback
              GLib::Idle.add do
                callback.call(result)
                GLib::Source::REMOVE
              end
            end
          rescue StandardError => e
            GLib::Idle.add do
              errorback.call(e)
              GLib::Source::REMOVE
            end
          end
        end
      end

      private

      def default_errorback(error)
        logger = Logger.new($stderr)
        logger.error("Unhandled exception in worker thread:\n#{error.message}\n#{error.backtrace.join("\n")}")
      end
    end
  end
end
