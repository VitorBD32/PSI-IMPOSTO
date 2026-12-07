# PSI-IMPOSTO

Calculadora do imposto do CNPJ técnico do psicólogo em 2027. Aplicação monolítica em Ruby on Rails para estimar CBS e IBS do atendimento autônomo, com a redução de 60% dos serviços de saúde.

A conta de 2027 segue estas premissas: CBS de referência 11,3% menos 0,1 ponto percentual, vezes 40% (4,48%); IBS de teste 0,1% vezes 40% (0,04%). Não abate créditos e não calcula imposto de renda, carnê-leão nem INSS.

## Banco local

O PostgreSQL desta máquina pede senha na porta 5432. O projeto usa um cluster só de desenvolvimento, com autenticação local, na porta 5433:

```powershell
bin\start-postgres.ps1
```

Os dados ficam em `%LOCALAPPDATA%\calculadora-tributos-pg`.

## Aplicação

O Ruby instalado em `C:\Ruby34` é de 32 bits e não compila o cliente do PostgreSQL. Use o Ruby 3.4 de 64 bits:

```powershell
$env:PATH = "$env:LOCALAPPDATA\Ruby34-x64\bin;" + $env:PATH
bundle install
bin/rails db:prepare db:seed
bin/rails server
```

Abra http://localhost:3000

## Vercel

A Vercel só entrega a aplicação se existir um `Dockerfile.vercel` na raiz. Sem ele, o deploy publica a pasta `public` e a página inicial responde 404.

Para garantir a persistência dos usuários, cálculos e sessões entre reinícios e redeploys, defina `DATABASE_URL` (ou `POSTGRES_URL`) com um PostgreSQL persistente e mantenha o mesmo `SECRET_KEY_BASE`. Em produção, a aplicação não faz fallback para SQLite temporário e falha no boot se essas variáveis não estiverem configuradas. O boot só aplica migrações pendentes e recarrega premissas e municípios. Se uma migração apagasse conta, senha, vínculo do Google, simulação, checklist ou comentário, o processo recusa iniciar. Quem já se cadastrou entra com a mesma senha ou com o Google, sem novo cadastro.

## Testes

```powershell
bin/rails test
bin/rails test:system
```

`test` cobre a calculadora, os modelos e os fluxos de integração. `test:system` percorre o formulário, o resultado e o checklist pela aplicação inteira.
