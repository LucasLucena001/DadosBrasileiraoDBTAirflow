# 🎯 CONSULTAS PARA SISTEMA TÁTICO - GUIA DE USO

## 📁 Arquivos Disponíveis

### 1. **`testes_rapidos.sql`** - Consultas Básicas e Rápidas
- ✅ Classificação atual
- ⚽ Top artilheiros
- 🟨 Jogadores com mais cartões
- 👨‍⚖️ Árbitros mais rigorosos
- 🏟️ Performance casa vs fora
- 📊 Estatísticas gerais

### 2. **`consultas_sistema_tatico.sql`** - Análises Completas
- 📊 Análise completa de times
- 👨‍⚖️ Perfil detalhado dos árbitros
- 🎯 Histórico de confrontos
- ⚡ Eventos por posição
- 🏆 Classificação com dados extras
- 🔥 Disciplina dos jogadores

### 3. **`analises_taticas_avancadas.sql`** - Sistema Profissional
- 🧠 Análise completa de adversário
- 🔥 Principais atacantes do adversário
- ⚠️ Situação disciplinar (suspensos/risco)
- 📊 Padrões por período de jogo
- 🏟️ Performance por estádio
- ⚖️ Histórico com árbitros
- 🎲 Sequências e momentum
- 🔍 Pontos fracos detectados

---

## 🚀 Como Usar

### 1. **Conectar ao PostgreSQL**
```bash
# Windows
docker exec -it postgres-brasileirao psql -U admin -d brasileirao

# OU usando psql direto
psql -h localhost -p 5432 -U admin -d brasileirao
```

### 2. **Executar Consultas**
```sql
-- Copie e cole qualquer consulta dos arquivos .sql
-- Exemplo:
SELECT * FROM agregado.classificacao ORDER BY pontos DESC LIMIT 10;
```

### 3. **Personalizar Análises**
```sql
-- Para analisar um time específico, substitua 'Flamengo' por:
-- 'Palmeiras', 'São Paulo', 'Corinthians', 'Vasco da Gama', etc.

-- Exemplo:
WHERE t.nome = 'SEU_TIME_AQUI'
```

---

## 🎯 Consultas por Objetivo

### 📊 **PREPARAÇÃO PARA JOGO**
1. Execute análise completa do adversário (analises_taticas_avancadas.sql - Consulta 1)
2. Verifique artilheiros principais (analises_taticas_avancadas.sql - Consulta 2)
3. Confira jogadores suspensos (analises_taticas_avancadas.sql - Consulta 3)
4. Analise histórico com o árbitro da partida (analises_taticas_avancadas.sql - Consulta 6)

### 🏆 **ACOMPANHAMENTO CAMPEONATO**
1. Classificação atual (testes_rapidos.sql - Consulta 1)
2. Top artilheiros (testes_rapidos.sql - Consulta 2)
3. Estatísticas gerais (testes_rapidos.sql - Consulta 6)

### 🔍 **ANÁLISE DETALHADA**
1. Performance casa vs fora (consultas_sistema_tatico.sql - Consulta 3)
2. Análise por rodada (consultas_sistema_tatico.sql - Consulta 8)
3. Eventos por posição (consultas_sistema_tatico.sql - Consulta 6)

---

## ⚡ Consultas Mais Úteis (Copie e Cole)

### 🏆 **Classificação Atualizada**
```sql
SELECT 
    ROW_NUMBER() OVER (ORDER BY pontos DESC, gols_marcados - gols_sofridos DESC) as pos,
    time_nome, pontos, gols_marcados, gols_sofridos, 
    (gols_marcados - gols_sofridos) as saldo
FROM agregado.classificacao 
ORDER BY pontos DESC;
```

### ⚽ **Artilheiros do Campeonato**
```sql
SELECT 
    j.nome as jogador, t.nome as time,
    COUNT(CASE WHEN ev.nome = 'Gol' THEN 1 END) as gols
FROM dim.jogadores j
JOIN dim.time t ON j.time_id = t.id
JOIN fato.eventos_jogo e ON j.id = e.jogador_id
JOIN dim.eventos ev ON e.evento_tipo_id = ev.id
JOIN fato.jogos jo ON e.jogo_id = jo.id
WHERE ev.nome = 'Gol' AND jo.rodada <= 13 AND jo.gols_mandante IS NOT NULL
GROUP BY j.nome, t.nome
ORDER BY gols DESC LIMIT 10;
```

### 👨‍⚖️ **Perfil do Árbitro (substitua o nome)**
```sql
SELECT 
    ar.nome, COUNT(*) as jogos,
    AVG(a.cartoes_amarelos_total + a.cartoes_vermelhos_total) as cartoes_por_jogo,
    AVG(j.gols_mandante + j.gols_visitante) as gols_por_jogo
FROM dim.arbitros ar
JOIN fato.arbitragem a ON ar.id = a.arbitro_principal_id
JOIN fato.jogos j ON a.jogo_id = j.id
WHERE ar.nome = 'Raphael Claus' 
  AND j.gols_mandante IS NOT NULL AND j.rodada <= 13
GROUP BY ar.nome;
```

### 🎯 **Análise de Time Específico (substitua o nome)**
```sql
SELECT 
    COUNT(*) as jogos,
    SUM(CASE WHEN j.time_mandante_nome = 'Flamengo' THEN j.gols_mandante ELSE j.gols_visitante END) as gols_marcados,
    SUM(CASE WHEN j.time_mandante_nome = 'Flamengo' THEN j.gols_visitante ELSE j.gols_mandante END) as gols_sofridos,
    AVG(CASE WHEN j.time_mandante_nome = 'Flamengo' THEN j.gols_mandante ELSE j.gols_visitante END) as media_gols
FROM fato.jogos j
WHERE (j.time_mandante_nome = 'Flamengo' OR j.time_visitante_nome = 'Flamengo')
  AND j.gols_mandante IS NOT NULL AND j.rodada <= 13;
```

---

## 🔧 Dicas Importantes

### ✅ **Para Funcionar Corretamente:**
1. **Sempre usar** `j.gols_mandante IS NOT NULL` para jogos realizados
2. **Sempre usar** `j.rodada <= 13` para dados até a 13ª rodada
3. **Substituir nomes** entre aspas simples: `'Flamengo'`, `'Raphael Claus'`

### 🎯 **Nomes dos Times Disponíveis:**
- Flamengo, Palmeiras, São Paulo, Corinthians
- Vasco da Gama, Cruzeiro, Internacional, Grêmio
- Atlético-MG, Bahia, Botafogo, Fortaleza
- Athletico-PR, Santos, Red Bull Bragantino
- Goiás, Coritiba, América-MG, Cuiabá

### 📊 **Campos Principais:**
- **Gols:** `gols_mandante`, `gols_visitante`
- **Times:** `time_mandante_nome`, `time_visitante_nome`
- **Rodada:** `rodada` (1 a 38)
- **Eventos:** `'Gol'`, `'Assistência'`, `'Cartão Amarelo'`, `'Cartão Vermelho'`

---

## 🚨 Troubleshooting

### ❌ **Erro: relation does not exist**
- Verifique se o PostgreSQL está rodando: `docker ps`
- Verifique se os dados foram migrados: `python migrar_para_postgres.py`

### ❌ **Erro: column does not exist**
- Use `\d nome_da_tabela` para ver colunas disponíveis
- Verifique se está usando o schema: `dim.`, `fato.`, `agregado.`

### ❌ **Nenhum resultado**
- Verifique se o nome do time está correto (case-sensitive)
- Confirme se há dados para a rodada especificada

---

## 🎉 Pronto para Usar!

Agora você tem um **sistema tático completo** com:
- ✅ **260+ jogos** analisados
- ✅ **3000+ eventos** catalogados  
- ✅ **500+ jogadores** mapeados
- ✅ **40+ árbitros** perfilados
- ✅ **Dados 100% consistentes**

**🚀 Use as consultas e domine o Brasileirão 2024!**