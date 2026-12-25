# frozen_string_literal: true

module Boton
  class SummaryPresenter
    def display(summaries)
      if summaries.empty?
        puts "\nNo hay resúmenes. Usa 'boton open YYYY-MM-DD' para crear uno.\n\n"
        return
      end

      puts '=' * 50
      puts format('%4s  %-25s %19s', 'ID', 'PERÍODO', 'TOTAL')
      puts '=' * 50
      summaries.each do |summary|
        period = "#{summary['periodo_inicio']} -> #{summary['periodo_fin'] || '(abierto)'}"
        puts format('%4d  %-25s $%18.2f', summary['id'], period, summary['total_cents'] / 100.0)
      end
      puts '=' * 50
    end
  end
end
