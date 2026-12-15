require_relative "./keys_transcoder"

module Hokusai::Automation
  class Error < StandardError; end
  
  # Public: A small log api for debugging automation
  module Log
    LEVELS = { "debug" => 0, "info" => 1, "warn" => 2, "error" => 3 }

    def self.level
      @level ||= LEVELS[ENV["LOG_LEVEL"].to_s] || 4
    end

    def self.debug(&block) = write(0, "DEBUG", &block)
    def self.info(&block)  = write(1, "INFO", &block)
    def self.warn(&block)  = write(2, "WARN", &block)
    def self.error(&block) = write(3, "ERROR", &block)

    def self.write(severity, label)
      if severity >= level
        message = "[automation #{label}] #{yield}" 
        case label
        when "DEBUG"
          puts message.green
        when "INFO"
          puts message.blue
        when "WARN"
          puts message.yellow
        when "ERROR"
          puts message.red
        end
      end
    end
  end

  CODE_TO_HML_KEY = {
    '\0' => :null,
    '\'' => :apostrophe,
    ',' => :comma,
    '-' => :minus,
    '.' => :period,
    '\\' => :slash,
    '0' => :zero,
    '1' => :one,
    '2' => :two,
    '3' => :three,
    "4" => :four,
    '5' => :five,
    '6' => :six,
    '7' => :seven,
    '8' => :eight,
    '9' => :nine,
    ';' => :semicolon,
    '=' => :equal,
    'A' => :a,
    'B' => :b,
    'C' => :c,
    'D' => :d,
    'E' => :e,
    'F' => :f,
    'G' => :g,
    'H' => :h,
    'I' => :i,
    'J' => :j,
    'K' => :k,
    'L' => :l,
    'M' => :m,
    'N' => :n,
    'O' => :o,
    'P' => :p,
    'Q' => :q,
    'R' => :r,
    'S' => :s,
    'T' => :t,
    'U' => :u,
    'V' => :v,
    'W' => :w,
    'X' => :x,
    'Y' => :y,
    'Z' => :z,
    'a' => :a,
    'b' => :b,
    'c' => :c,
    'd' => :d,
    'e' => :e,
    'f' => :f,
    'g' => :g,
    'h' => :h,
    'i' => :i,
    'j' => :j,
    'k' => :k,
    'l' => :l,
    'm' => :m,
    'n' => :n,
    'o' => :o,
    'p' => :p,
    'q' => :q,
    'r' => :r,
    's' => :s,
    't' => :t,
    'u' => :u,
    'v' => :v,
    'w' => :w,
    'x' => :x,
    'y' => :y,
    'z' => :z,
    '[' => :left_bracket,
    '/' => :backslash,
    ']' => :right_bracket,
    '~' => :grave,
    ' ' => :space,
    '\e' => :escape,
  }.merge(KeysTranscoder::KEYS.to_h { |k, v| [k, k]})
end