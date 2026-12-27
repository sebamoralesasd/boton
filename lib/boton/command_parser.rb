# frozen_string_literal: true

require 'date'

module Boton
  class CommandParser
    FILTER_FLAGS = %w[--filtro -f].freeze
    FILTERABLE_ACTIONS = %i[list all summary].freeze

    # Parse command line arguments and return action hash
    # @param args [Array<String>] command line arguments
    # @return [Hash] hash with :action and optional :date keys
    def self.parse(args)
      new.parse(args)
    end

    # Instance method for parsing
    # @param args [Array<String>] command line arguments
    # @return [Hash] hash with :action and optional :date keys
    def parse(args)
      args = args.dup
      index = args.index { |arg| FILTER_FLAGS.include?(arg) }
      return parse_command(args) unless index

      _, term = args.slice!(index, 2)
      apply_filter(parse_command(args), term)
    end

    private

    def parse_command(args)
      args = args.dup
      local = !args.delete('--local').nil?
      command = args[0]

      case command
      when nil
        # Sin argumentos: sync hoy
        { action: :sync, date: Date.today, local: local }

      when 'list', 'all'
        parse_listing(command, args[1])

      when 'resumenes'
        { action: :summaries }

      when 'resumen'
        if args[1]&.match?(/\A\d+\z/)
          { action: :summary, id: args[1].to_i }
        else
          { action: :error, message: 'Especificar id: boton resumen ID' }
        end

      when 'help', '-h', '--help'
        { action: :help }

      when 'ayer'
        # Sincronizar transacciones de ayer
        { action: :sync, date: Date.today - 1, local: local }

      when 'desde'
        # Sincronizar desde una fecha hasta hoy
        if args[1]
          date_start = parse_date_or_keyword(args[1])
          { action: :sync_range, date_start: date_start, date_end: Date.today, local: local }
        else
          { action: :error, message: 'Especificar fecha o palabra clave: boton desde YYYY-MM-DD|ayer' }
        end

      when 'open'
        # Abrir nuevo resumen (cierra el anterior si existe)
        if args[1]
          { action: :open, date: parse_date_or_keyword(args[1]) }
        else
          { action: :error, message: 'Especificar fecha: boton open YYYY-MM-DD' }
        end

      when 'reversos'
        # Buscar reversos de una fecha (hoy por defecto) y marcarlos en la DB
        if local
          { action: :error, message: "El comando 'reversos' requiere Gmail y no admite --local" }
        elsif args[1]
          { action: :reversos, date: parse_date_or_keyword(args[1]) }
        else
          { action: :reversos, date: Date.today }
        end

      when /^\d{4}-\d{2}-\d{2}$/
        # Fecha directa: sync esa fecha
        { action: :sync, date: parse_date_or_keyword(command), local: local }

      else
        { action: :error, message: "Comando desconocido: #{command}" }
      end
    rescue ArgumentError
      { action: :error, message: 'Formato de fecha inválido. Usar: YYYY-MM-DD' }
    end

    def parse_listing(command, arg)
      return { action: command.to_sym, date: nil, search_term: nil } unless arg

      unless date_argument?(arg)
        message = "Argumento no válido: #{arg}. Usar: boton #{command} [FECHA] [--filtro PALABRA]"
        return { action: :error, message: message }
      end

      { action: command.to_sym, date: parse_date_or_keyword(arg), search_term: nil }
    end

    def apply_filter(cmd, term)
      return cmd if cmd[:action] == :error

      if term.nil? || term.start_with?('-')
        { action: :error, message: 'Especificar palabra: --filtro PALABRA' }
      elsif !FILTERABLE_ACTIONS.include?(cmd[:action])
        { action: :error, message: '--filtro sólo se usa con list, all y resumen' }
      elsif cmd[:date]
        { action: :error, message: '--filtro no se combina con una fecha' }
      else
        cmd.merge(search_term: term)
      end
    end

    # Check if an argument looks like a date (YYYY-MM-DD) or a date keyword
    # @param input [String] argument to check
    # @return [Boolean] true if it can be parsed as a date
    def date_argument?(input)
      %w[ayer hoy].include?(input) || input.match?(/^\d{4}-\d{2}-\d{2}$/)
    end

    # Parse date or keyword (e.g., 'ayer', 'hoy')
    # @param input [String] date string or keyword
    # @return [Date] parsed date
    def parse_date_or_keyword(input)
      case input
      when 'ayer'
        Date.today - 1
      when 'hoy'
        Date.today
      else
        raise ArgumentError unless input.match?(/\A\d{4}-\d{2}-\d{2}\z/)

        Date.strptime(input, '%Y-%m-%d')
      end
    end
  end
end
