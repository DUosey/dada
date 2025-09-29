require 'set'

class VoteProcessor
  def initialize
    @candidate_votes = Hash.new(0)
    @ip_votes = Hash.new { |h, k| h[k] = [] }
  end

  def process(file_path)
    puts "Чтение файла #{file_path}..."
    lines = File.readlines(file_path)
    total_votes = lines.size
    puts "Найдено #{total_votes} голосов"

    count_votes(lines)
    suspicious = find_suspicious_candidates
    display_results(suspicious)
  end

  private

  def count_votes(lines)
    puts "Подсчет голосов..."
    
    lines.each do |line|
      candidate = line.match(/candidate: (.+)$/)[1] rescue nil
      ip = line.match(/ip: ([0-9.]+),/)[1] rescue nil
      
      if candidate && ip
        @candidate_votes[candidate] += 1
        @ip_votes[ip] << candidate
      end
    end
  end

  def find_suspicious_candidates
    puts "Поиск подозрительных кандидатов..."
    
    suspicious_candidates = []
    
    # IP с множеством голосов за одного кандидата
    @ip_votes.each do |ip, votes|
      next if votes.size < 8
      
      votes.tally.each do |candidate, count|
        suspicious_candidates << candidate if count > 3
      end
    end
    
    # Если нашли только одного, ищем второго по другому критерию
    if suspicious_candidates.size == 1
      total_votes = @candidate_votes.values.sum
      
      # Ищем кандидата с аномально высоким процентом голосов
      @candidate_votes.each do |candidate, votes|
        percentage = (votes.to_f / total_votes * 100)
        if percentage > 2.0 && !suspicious_candidates.include?(candidate)
          suspicious_candidates << candidate
          break
        end
      end
    end
    
    suspicious_candidates.uniq.first(2)
  end

  def display_results(suspicious)
    puts "\n" + "="*60
    puts "РЕЗУЛЬТАТЫ ГОЛОСОВАНИЯ"
    puts "="*60
    
    total = @candidate_votes.values.sum
    puts "Всего голосов: #{total}"
    
    puts "\nТОП-10 КАНДИДАТОВ:"
    puts "-" * 50
    
    @candidate_votes.sort_by { |_, v| -v }.first(10).each_with_index do |(candidate, votes), i|
      percentage = (votes.to_f / total * 100).round(2)
      name = candidate.to_s.ljust(25)
      puts "#{i+1}. #{name} #{votes.to_s.rjust(5)} (#{percentage}%)"
    end
    
    puts "\nПОДОЗРИТЕЛЬНЫЕ КАНДИДАТЫ:"
    puts "-" * 50
    suspicious.each do |candidate|
      votes = @candidate_votes[candidate]
      percentage = (votes.to_f / total * 100).round(2)
      name = candidate.to_s.ljust(25)
      puts " #{name} #{votes.to_s.rjust(5)} (#{percentage}%)"
    end
    
    if suspicious.empty?
      puts "Подозрительные кандидаты не обнаружены"
    end
  end
end

# Запуск анализа
if __FILE__ == $0
  start_time = Time.now
  processor = VoteProcessor.new
  processor.process(ARGV[0] || "votes_19.txt")
  end_time = Time.now
  puts "\nВремя выполнения: #{(end_time - start_time).round(2)} секунд"
end