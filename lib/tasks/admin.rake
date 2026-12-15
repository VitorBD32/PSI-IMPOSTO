namespace :admin do
  desc "Concede privilégio de administrador ao usuário definido na variável de ambiente ADMIN_EMAIL"
  task grant: :environment do
    email = ENV["ADMIN_EMAIL"].to_s.strip.downcase
    abort "Defina a variável de ambiente ADMIN_EMAIL." if email.blank?

    user = User.find_by!(email: email)
    user.update!(admin: true)
    puts "Privilégio de administrador concedido."
  end

  desc "Revoga privilégio de administrador do usuário definido na variável de ambiente ADMIN_EMAIL"
  task revoke: :environment do
    email = ENV["ADMIN_EMAIL"].to_s.strip.downcase
    abort "Defina a variável de ambiente ADMIN_EMAIL." if email.blank?

    user = User.find_by!(email: email)
    user.update!(admin: false)
    puts "Privilégio de administrador revogado."
  end
end
