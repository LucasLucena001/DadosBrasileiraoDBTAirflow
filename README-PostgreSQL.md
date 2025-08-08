# 🏆 PostgreSQL Brasileirão Série A

Sistema completo de banco de dados PostgreSQL para simulação do Campeonato Brasileiro Série A.

## 📊 Dados Inclusos

### 🏛️ Dimensões (8 tabelas)
- **dim_arbitros** - 45 árbitros profissionais
- **dim_estadios** - 18 estádios brasileiros  
- **dim_eventos** - 18 tipos de eventos
- **dim_jogadores** - 419 jogadores
- **dim_posicao** - 13 posições táticas
- **dim_rodada** - 38 rodadas do campeonato
- **dim_tecnicos** - 20 técnicos
- **dim_time** - 20 times da Série A

### ⚽ Fatos (5 tabelas)
- **fato_arbitragem** - 380 designações de arbitragem
- **fato_escalacao** - 12,401 escalações 
- **fato_estatisticas_jogador** - 2,321 performances individuais
- **fato_eventos_jogo** - 839 eventos (gols, cartões)
- **fato_jogos** - 380 confrontos e resultados

### 📈 Agregadas (2 tabelas)
- **tabela_artilharia** - 146 artilheiros
- **tabela_classificacao** - 20 times classificados

**TOTAL: 15 tabelas com 17,078 registros**

## 🚀 Como Usar

### 1️⃣ **Iniciar PostgreSQL**
```bash
# Execute o arquivo
start-postgres.cmd

# Ou use Docker Compose diretamente
docker-compose -f docker-compose-postgres.yml up -d
```

### 2️⃣ **Migrar Dados**
```bash
# Instalar dependências Python (se necessário)
pip install psycopg2-binary sqlalchemy pandas openpyxl

# Executar migração
python migrar_para_postgres.py
```

### 3️⃣ **Acessar Banco**

#### 📊 **Via pgAdmin (Interface Web)**
- URL: http://localhost:8081
- Email: ${PGADMIN_EMAIL}
- Senha: ${PGADMIN_PASSWORD}

#### 🔌 **Conexão Direta**
- Host: localhost
- Porta: 5433
- Database: brasileirao_db
- Usuário: brasileirao_user
- Senha: ${POSTGRES_PASSWORD}

## 📂 Estrutura dos Schemas

```sql
-- Schemas organizados
dim.*      -- Tabelas dimensão
fato.*     -- Tabelas fato
agregado.* -- Tabelas agregadas
```

## 🔧 Arquivos de Configuração

- **docker-compose-postgres.yml** - Configuração dos containers
- **init-scripts/01-create-schemas.sql** - Inicialização automática
- **migrar_para_postgres.py** - Script de migração
- **lista_migracao_postgresql.txt** - Lista das tabelas

## 📊 Exemplos de Consultas

### 🏆 **Top 10 Artilheiros**
```sql
SELECT jogador_nome, time_nome, total_gols 
FROM agregado.artilharia 
ORDER BY total_gols DESC 
LIMIT 10;
```

### ⚽ **Próximos Jogos**
```sql
SELECT 
    r.nome as rodada,
    j.time_mandante_nome,
    j.time_visitante_nome
FROM fato.jogos j
JOIN dim.rodada r ON j.rodada_id = r.id
WHERE j.gols_mandante IS NULL
ORDER BY r.numero;
```

### 📈 **Classificação Atual**
```sql
SELECT posicao, nome_time, pontos, jogos, vitorias 
FROM agregado.classificacao 
ORDER BY posicao;
```

### 🔴 **Jogadores com Mais Cartões**
```sql
SELECT 
    e.jogador_nome,
    e.time_nome,
    SUM(e.cartoes_amarelos) as amarelos,
    SUM(e.cartoes_vermelhos) as vermelhos
FROM fato.estatisticas_jogador e
GROUP BY e.jogador_nome, e.time_nome
ORDER BY (SUM(e.cartoes_amarelos) + SUM(e.cartoes_vermelhos) * 2) DESC
LIMIT 10;
```

## 🛠️ Comandos Úteis

### **Parar Containers**
```bash
stop-postgres.cmd
```

### **Ver Logs**
```bash
docker-compose -f docker-compose-postgres.yml logs
```

### **Backup do Banco**
```bash
docker exec brasileirao-postgres pg_dump -U brasileirao_user brasileirao_db > backup.sql
```

### **Restaurar Backup**
```bash
docker exec -i brasileirao-postgres psql -U brasileirao_user brasileirao_db < backup.sql
```

## 🎯 Performance

O container está otimizado para:
- 200 conexões simultâneas
- 256MB shared_buffers
- 1GB effective_cache_size
- Tracking de estatísticas habilitado

## 🔧 Troubleshooting

### **Container não inicia**
- Verifique se Docker Desktop está rodando
- Verifique se porta 5432 está disponível

### **Erro de conexão**
- Aguarde ~30 segundos após `docker-compose up`
- Verifique logs: `docker-compose logs postgres-brasileirao`

### **pgAdmin não carrega**
- Aguarde inicialização completa
- Acesse: http://localhost:8081

## 🎉 Pronto!

Seu banco PostgreSQL do Brasileirão está configurado e pronto para análises profissionais!

Para suporte: consulte os logs dos containers ou a documentação do PostgreSQL.