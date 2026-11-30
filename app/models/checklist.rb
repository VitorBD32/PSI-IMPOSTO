class Checklist < ApplicationRecord
  belongs_to :user, optional: true

  QUESTIONS = {
    receita_saude: "Recibo de toda sessão no Receita Saúde?",
    carne_leao: "Carnê-leão pago todo mês?",
    income_tax_filed: "Declarações de imposto de renda entregues?",
    iss_current: "Cadastro na prefeitura e ISS em dia?",
    inss_individual: "INSS como contribuinte individual?"
  }.freeze

  QUESTIONS.each_key do |question|
    validates question, inclusion: { in: [ true, false ], message: "escolha sim ou não" }
  end

  def pending_questions
    QUESTIONS.select { |question, _label| public_send(question) == false }
  end

  def ready?
    pending_questions.empty?
  end
end
