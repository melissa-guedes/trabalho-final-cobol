# Explicação completa do sistema PRODUTOS

Material de estudo para a apresentação. O código não tem comentários; tudo está explicado aqui.

## 1. Visão geral

O programa (GnuCOBOL/OpenCOBOL no Windows) lê um arquivo sequencial de produtos, guarda os dados em um banco relacional (PostgreSQL), permite CRUD por telas e exporta tudo para um arquivo indexado. Existem **três formas de armazenamento**:

| Tipo | Arquivo / local | Papel |
|---|---|---|
| Sequencial (line sequential) | `PRODUTOS.TXT` | Entrada: só se lê do começo ao fim |
| Banco relacional | tabela `produtos` no PostgreSQL | Armazenamento principal, manipulado por SQL |
| Indexado | `PRODUTOS.IDX` | Saída: acesso direto por chave |

Fluxo: `PRODUTOS.TXT` → (opção 1) → tabela `produtos` → (opção 6) → `PRODUTOS.IDX` → (opção 7) listagem.

## 2. Como o COBOL conversa com o PostgreSQL

O GnuCOBOL 2.0.0 não tem precompilador de SQL embutido (`EXEC SQL`). A solução usada é:

1. O COBOL **monta o comando SQL** em uma variável de texto (`WS-SQL`) usando `STRING`.
2. O COBOL monta uma linha de comando do Windows com o cliente do PostgreSQL, o `psql`, e executa com `CALL "SYSTEM"`:

```
psql -h localhost -p 5432 -U postgres -d produtosdb -q -t -A -F "|" -c "<SQL>" > SQLOUT.TMP 2> SQLERR.TMP
```

3. O **PostgreSQL executa o SQL** de verdade. O COBOL só envia e recebe.
4. O resultado vem de duas formas:
   - **Código de retorno** do comando (`RETURNING WS-RC`): 0 = o SQL funcionou; diferente de 0 = erro (chave duplicada, banco fora do ar etc.). O programa converte isso na flag `WS-SQL-OK` (S/N).
   - **Arquivo `SQLOUT.TMP`**: contém o resultado de um `SELECT`, uma linha por registro, campos separados por `|`. O COBOL abre esse arquivo como um arquivo sequencial comum e lê.

Significado das opções do `psql`:

| Opção | Efeito |
|---|---|
| `-h -p -U -d` | servidor, porta, usuário e banco |
| `-q` | silencioso (sem mensagens como "INSERT 0 1") |
| `-t` | sem cabeçalho das colunas |
| `-A` | sem alinhamento/espaços extras |
| `-F "\|"` | separador de campos é `\|` |
| `-c "..."` | executa este comando SQL |
| `> SQLOUT.TMP` | redireciona o resultado para um arquivo |
| `2> SQLERR.TMP` | redireciona as mensagens de erro para outro arquivo |

**Senha:** o programa define a variável de ambiente `PGPASSWORD` (`DISPLAY ... UPON ENVIRONMENT-NAME` / `ENVIRONMENT-VALUE`). O `psql` lê essa variável sozinho, então a senha não aparece no comando.

**Preço:** para não depender de vírgula ou ponto decimal, o COBOL envia o preço em centavos e o SQL divide: `24990/100.0` vira `249.90`. Na volta, o COBOL separa a parte inteira e a decimal do texto `249.90`.

**Proteção do texto digitado:** nome e categoria passam por `9050-LIMPAR-TEXTO`, que troca por espaço caracteres que quebrariam o comando (aspas, apóstrofo, `|`, `%`, `&`, `<`, `>`, `^`, `$`, `\`, crase). Isso impede que o texto digitado vire parte do comando.

**Por que essa solução?** O compilador instalado (OpenCobolIDE, GnuCOBOL 2.0.0) não traz precompilador SQL, e instalar um no Windows com esse compilador é arriscado. Chamar o `psql` funciona em qualquer versão, e o banco continua fazendo todo o trabalho relacional (chave primária, restrições, consultas).

**Limitação para saber admitir:** a integração é por linha de comando, não por SQL embutido no código; cada operação abre uma conexão nova, o que é mais lento que uma conexão aberta (por isso a importação demora alguns segundos).

## 3. Estrutura do banco

```
CREATE TABLE IF NOT EXISTS produtos (
    codigo     INTEGER      PRIMARY KEY,
    nome       VARCHAR(30)  NOT NULL,
    categoria  VARCHAR(15)  NOT NULL,
    preco      NUMERIC(8,2) NOT NULL CHECK (preco >= 0),
    quantidade INTEGER      NOT NULL CHECK (quantidade >= 0)
)
```

- `PRIMARY KEY` em `codigo`: identifica unicamente cada produto e **impede duplicidade no nível do banco** (segunda proteção além da verificação no programa).
- `NOT NULL`: campos obrigatórios.
- `CHECK`: restrições de domínio (preço e quantidade não negativos).
- `NUMERIC(8,2)`: 8 dígitos no total, 2 decimais (dinheiro nunca em ponto flutuante).
- `IF NOT EXISTS`: o programa pode rodar várias vezes sem erro de "tabela já existe".

## 4. Divisões do programa

### IDENTIFICATION DIVISION
Só dá o nome ao programa (`PRODUTOS`).

### ENVIRONMENT DIVISION
- `DECIMAL-POINT IS COMMA`: vírgula decimal e ponto de milhar (padrão brasileiro) nos números mostrados e digitados. Não muda como os dados são gravados.
- `FILE-CONTROL` define quatro arquivos:
  - `ARQ-SEQ` → `PRODUTOS.TXT`, `LINE SEQUENTIAL`: entrada de dados.
  - `ARQ-IDX` → `PRODUTOS.IDX`, `INDEXED`:
    - `ACCESS MODE IS DYNAMIC`: permite acesso sequencial e aleatório no mesmo arquivo.
    - `RECORD KEY IS IDX-CODIGO`: **chave primária**, única.
    - `ALTERNATE RECORD KEY IS IDX-NOME WITH DUPLICATES`: **chave alternativa** pelo nome; `WITH DUPLICATES` porque dois produtos podem ter o mesmo nome.
  - `ARQ-SQL` → `SQLOUT.TMP`: resultado dos `SELECT` (line sequential).
  - `ARQ-ERR` → `SQLERR.TMP`: mensagens de erro do `psql`.
  - Cada arquivo tem um `FILE STATUS` (variável de 2 caracteres com o resultado de cada operação: `00` = ok, `02` = ok mas chave alternativa duplicada, `35` = arquivo não existe, `22` = chave primária duplicada).

### DATA DIVISION

**FILE SECTION**: layouts dos registros.
- `REG-SEQ` (64 bytes): código 6 + nome 30 + categoria 15 + preço 8 (`9(06)V99`; o `V` é vírgula implícita e não ocupa espaço) + quantidade 5.
- `REG-IDX`: mesmo layout, com prefixo `IDX-`.
- `REG-SQL` e `REG-ERR`: linha de texto de 200 caracteres.

**WORKING-STORAGE SECTION**:
- `FS-xxx`: status de cada arquivo.
- `WS-OPCAO`: opção do menu.
- Flags de 1 caractere: `WS-FIM` (fim de laço), `WS-VALIDO` (linha do arquivo válida), `WS-EXISTE` (S/N/E: produto existe / não existe / erro), `WS-ACHOU` (S/N/E: resultado da busca), `WS-SQL-OK` (S/N: o último comando SQL deu certo), `WS-TEM-LINHA` (o `SELECT` retornou pelo menos uma linha).
- `WS-MSG` (mensagem ao usuário) e `WS-TITULO` (título das telas).
- Contadores: importação (`WS-CONT-OK`, `WS-CONT-REJ`), exportação (`WS-CONT-EXP`, `WS-CONT-ERR`) e `WS-TOTAL` (listagem). `WS-LINHA` é a linha atual da tela na listagem.
- Campos editados (`WS-NUM-ED`, `WS-PRECO-LISTA`): os `Z` suprimem zeros à esquerda.
- Dados de conexão: `WS-DB-HOST`, `WS-DB-PORT`, `WS-DB-NAME`, `WS-DB-USER`, `WS-DB-PASS`.
- Para montar comandos: `WS-ASPAS` (o caractere `"`), `WS-PSQL` (início fixo do comando), `WS-SQL` (comando SQL do momento), `WS-CMD` (comando completo), `WS-RC` (retorno), `WS-CENTAVOS` (preço × 100).
- `WS-PROIBIDOS` / `WS-BRANCOS`: caracteres perigosos (em hexadecimal) e espaços equivalentes, usados no `INSPECT CONVERTING`.
- `WS-CAMPOS-TEXTO`: campos de texto que recebem o `UNSTRING` da linha lida do banco.
- `WS-PRODUTO`: grupo com os campos de trabalho do produto. Agrupar permite `INITIALIZE WS-PRODUTO` (zera números e limpa textos de uma vez). `WS-PRECO-ED` (`9(06),99`) é a versão digitável do preço na tela; depois do `ACCEPT` faço `MOVE WS-PRECO-ED TO WS-PRECO`, que converte para o numérico puro.

**SCREEN SECTION**: telas declarativas.
- `SC-LIMPA`: limpa a tela.
- `SC-MENU`: menu com as 8 opções e um campo de entrada.
- `SC-CHAVE`: pede só o código (usada em consulta, alteração e exclusão; o título vem de `WS-TITULO`).
- `SC-INCLUSAO`: **tela de entrada** de dados.
- `SC-ALTERACAO`: igual, mas o código aparece só para leitura (é a chave primária e não deve mudar).
- `SC-SAIDA`: **tela de saída**, só exibe, com preço formatado.

`USING` = mostra o valor e aceita digitação; `FROM` = só mostra.

## 5. PROCEDURE DIVISION, parágrafo por parágrafo

Numeração: 1000 = início/fim, 2000 = menu, 3000 = importação, 4000 a 7000 = CRUD, 8000 = exportação e listagem, 9000 = utilitários e acesso ao banco.

### 0000-PRINCIPAL
Conecta, cria a tabela se não existir, repete o menu até a opção 8, encerra (`STOP RUN`).

### 1000-CONECTAR
Define `PGPASSWORD`, monta o início do comando `psql` em `WS-PSQL` e testa a conexão com `SELECT 1`. Se falhar, mostra "Falha ao conectar" e a primeira linha de `SQLERR.TMP` (o motivo) e encerra, pois sem banco o sistema não funciona.

### 1100-CRIAR-TABELA
Monta e executa o `CREATE TABLE IF NOT EXISTS`. Se falhar, encerra.

### 1200-ENCERRAR
Apaga os arquivos temporários (`CBL_DELETE_FILE`) e mostra "Sistema encerrado".

### 2000-MENU
Zera `WS-OPCAO`, desenha o menu, lê a opção e usa `EVALUATE` para chamar o parágrafo certo. A opção 8 faz `CONTINUE` e o laço do `0000-PRINCIPAL` termina. Outra opção mostra "Opcao invalida".

### 3000-IMPORTAR (Etapa 1)
1. Zera contadores.
2. Abre `PRODUTOS.TXT`. Se `FS-SEQ` ≠ "00" (não existe), avisa e volta.
3. Laço `READ ... AT END` até o fim; para cada registro chama `3100-PROCESSAR-LINHA`.
4. Fecha o arquivo e mostra o resultado (`3200`: importados e rejeitados).

### 3100-PROCESSAR-LINHA
- Ignora linha totalmente em branco (não conta).
- Chama `3110-VALIDAR-LINHA`. Se válida, copia os campos para `WS-PRODUTO` e verifica no banco se já existe (`9100`):
  - existe → **rejeitado** (duplicado, regra do enunciado);
  - não existe → insere (`9200`); sucesso soma em importados, falha em rejeitados.
- Linha inválida → rejeitada.

### 3110-VALIDAR-LINHA
Valida com `IS NUMERIC` código, preço e quantidade, e depois checa código > 0 e nome não vazio. Os `IF` são aninhados para comparar só depois de garantir que é numérico. Linha curta (completada com espaços) ou com letras no lugar de número falha aqui.

### 3200-MOSTRAR-IMPORTACAO
Tela com a quantidade de registros importados e rejeitados.

### 4000-INCLUIR (2.1)
Limpa o grupo, mostra a tela de entrada, lê os dados e converte o preço. Exige código e nome. Verifica duplicidade com `9100`:
- `S` → "Ja existe produto com este codigo";
- `E` → erro de banco;
- `N` → insere com `9200` e informa sucesso ou falha.

### 5000-CONSULTAR (2.2)
Pede o código e chama `9300-BUSCAR`. Achou (`S`): tela de saída. Não achou (`N`): "Produto nao encontrado" (a mensagem informativa do enunciado). Erro (`E`): erro de banco.

### 6000-ALTERAR (2.3)
Pede o código, busca. Se achou, copia o preço para o campo digitável, mostra a tela de alteração com os valores atuais, lê as mudanças, valida que o nome não ficou em branco e atualiza com `9400-ATUALIZAR`.

### 7000-EXCLUIR (2.4)
Pede o código, busca, mostra os dados e pergunta "Confirma a exclusao (S/N)?". Só com `S` ou `s` chama `9500-EXCLUIR-REGISTRO`; senão mostra "Exclusao cancelada".

### 8000-EXPORTAR (Etapa 3)
1. `CALL "CBL_DELETE_FILE"` apaga o `PRODUTOS.IDX` se existir (requisito: apagar ou regravar). O `OPEN OUTPUT` seguinte também recria o arquivo vazio, então é uma garantia dupla.
2. `OPEN OUTPUT ARQ-IDX`. Se falhar (`FS-IDX` ≠ "00"), avisa (tratamento de erro na criação).
3. Executa `SELECT codigo,nome,categoria,preco,quantidade FROM produtos ORDER BY codigo`, que grava o resultado em `SQLOUT.TMP`. Se falhar, fecha o arquivo e avisa.
4. Chama `8050-GRAVAR-INDEXADO`, fecha o indexado e mostra o resultado (`8200`: exportados e com erro).

### 8050-GRAVAR-INDEXADO e 8100-LER-E-GRAVAR
`8050` abre `SQLOUT.TMP` e lê linha por linha. Para cada linha, `8100`:
1. troca o caractere CR (que o Windows põe no fim da linha) por espaço;
2. separa os campos com `UNSTRING ... DELIMITED BY "|"`;
3. converte preço (`9800`) e números (`FUNCTION NUMVAL`);
4. move para `REG-IDX` e faz `WRITE`. Se `FS-IDX` for "00" ou "02", soma exportado; senão soma erro (tratamento de erro na gravação).

O `02` ocorre quando a chave alternativa (nome) já existia; é permitido por causa do `WITH DUPLICATES`, então é sucesso.

### 8500-LISTAR-INDEXADO (opção 7)
Abre o indexado para leitura. Se não existe (status ≠ "00"), diz "Exporte antes". Senão mostra o cabeçalho e faz `READ ... NEXT RECORD` até o fim; como o acesso é `DYNAMIC`, o `READ NEXT` percorre na ordem da chave primária. No final mostra o total.

### 8600-CABECALHO-LISTA e 8700-LINHA-LISTA
O cabeçalho limpa a tela e escreve os títulos; `WS-LINHA` começa na linha 5. A cada registro, `8700` escreve uma linha em `LINE WS-LINHA` e incrementa. Passou da linha 20, faz pausa e redesenha o cabeçalho (**paginação**).

### 9000-MOSTRAR-MSG e 9010-PAUSA
Exibe `WS-MSG` na linha 22 em destaque, espera ENTER e limpa a mensagem. Centraliza as mensagens ao usuário.

### 9050-LIMPAR-TEXTO
`INSPECT ... CONVERTING` troca os caracteres proibidos de nome e categoria por espaços (explicado na seção 2).

### 9100-VERIFICAR-EXISTE
Executa `SELECT COUNT(*) FROM produtos WHERE codigo = <n>`. Erro → `E`. Senão lê a primeira linha do resultado: contagem > 0 → `S`; senão `N`.

### 9200-INSERIR
Limpa o texto, calcula os centavos, monta o `INSERT INTO produtos (...) VALUES (...)` e executa. O resultado fica em `WS-SQL-OK`.

### 9300-BUSCAR
Executa `SELECT nome,categoria,preco,quantidade FROM produtos WHERE codigo = <n>`. Erro → `WS-ACHOU = "E"`. Sem linha no resultado → `"N"`. Com linha: separa os campos, converte e preenche `WS-PRODUTO`, `"S"`.

### 9400-ATUALIZAR / 9500-EXCLUIR-REGISTRO
Montam e executam o `UPDATE ... WHERE codigo = ...` e o `DELETE FROM produtos WHERE codigo = ...`.

### 9600-EXECUTAR-SQL
Coração da integração com o banco:
1. apaga `SQLOUT.TMP` e `SQLERR.TMP` antigos (para nunca ler resultado velho);
2. monta o comando completo (`psql ... -c "<SQL>" > SQLOUT.TMP 2> SQLERR.TMP`);
3. executa com `CALL "SYSTEM"` e guarda o retorno em `WS-RC`;
4. `WS-RC = 0` → `WS-SQL-OK = "S"`; senão `"N"`.

### 9700-LER-PRIMEIRA-LINHA
Abre `SQLOUT.TMP`, lê a primeira linha em `REG-SQL`, tira o CR e marca `WS-TEM-LINHA`. Arquivo vazio (SELECT sem resultado) significa "nenhum registro".

### 9800-CONVERTER-PRECO
O PostgreSQL devolve o preço como texto `249.90`. O `UNSTRING` separa pelo ponto, e `FUNCTION NUMVAL` converte as duas partes em número: parte inteira + decimais / 100.

## 6. Mapa: requisito do enunciado → onde está

| Requisito | Onde |
|---|---|
| Abrir sequencial, ler até o fim | `3000-IMPORTAR` |
| Interpretar campos do registro | `REG-SEQ` e `3100` |
| Gravar no banco | `9200-INSERIR` |
| Evitar duplicidade, descartar | `9100` + contador de rejeitados; `PRIMARY KEY` no banco |
| Informar importados/rejeitados | `3200` |
| Estrutura do banco com chave primária | `1100-CRIAR-TABELA` |
| Menu principal (8 opções) | `SC-MENU` e `2000-MENU` |
| Inclusão com tela de entrada | `4000` / `SC-INCLUSAO` |
| Consulta por chave, mensagem se não achar, tela de saída | `5000` / `9300` / `SC-SAIDA` |
| Alteração | `6000` / `9400` |
| Exclusão com confirmação | `7000` / `9500` |
| Comandos SQL | `9200`, `9300`, `9400`, `9500`, `9100`, `1100` |
| Exportar para indexado (apagar/regravar antes) | `8000` |
| Chave primária e alternativa | `FILE-CONTROL` (`RECORD KEY`, `ALTERNATE RECORD KEY`) |
| Tratamento de erros na criação/gravação | `FS-IDX` em `8000` e `8100`; `WS-SQL-OK` |
| Listar o indexado | `8500` |
| Organização do código | parágrafos numerados por assunto |

## 7. Perguntas que o professor pode fazer (com respostas)

**Por que não usou `EXEC SQL` (SQL embutido)?**
O compilador instalado (GnuCOBOL 2.0.0 do OpenCobolIDE) não tem precompilador de SQL. A alternativa foi o COBOL montar o SQL e enviar ao PostgreSQL pelo cliente `psql`. O SQL e as regras do banco são os mesmos; só muda o canal de comunicação.

**Como o COBOL sabe se o comando deu certo?**
Pelo código de retorno do `CALL "SYSTEM"`: 0 é sucesso. Para consultas, também lê o arquivo de resultado.

**Como o resultado do `SELECT` chega ao COBOL?**
O `psql` grava em `SQLOUT.TMP`, uma linha por registro com campos separados por `|`. O COBOL lê esse arquivo e separa os campos com `UNSTRING`.

**Por que `SELECT COUNT(*)` antes de inserir, se já existe `PRIMARY KEY`?**
Para tratar o duplicado de forma controlada: contar como "rejeitado" e mostrar mensagem amigável. A `PRIMARY KEY` continua como proteção final.

**Por que o preço vai em centavos?**
Para evitar problemas de vírgula/ponto decimal entre COBOL e banco: envio `24990/100.0` e o SQL calcula 249,90.

**E se o usuário digitar aspas ou símbolos no nome?**
`9050-LIMPAR-TEXTO` troca esses caracteres por espaço antes de montar o comando, evitando que o texto vire parte do comando (injeção).

**Qual a diferença entre chave primária e alternativa no indexado?**
A primária (`codigo`) é única e é o caminho principal de acesso. A alternativa (`nome`) permite localizar registros por outro campo e aceita repetição (`WITH DUPLICATES`).

**Por que `ACCESS MODE IS DYNAMIC`?**
Permite ler sequencialmente (listagem com `READ NEXT`) e também acessar por chave, no mesmo arquivo.

**O que é `FILE STATUS`?**
Variável que recebe o código de resultado de cada operação de arquivo. Com ela o programa não aborta em erro e pode tratá-lo.

**Por que o `V` em `9(06)V99`?**
É a vírgula decimal *implícita*: ocupa zero bytes. O valor 249,90 é guardado como `00024990`.

**Por que linhas curtas ou com letras no arquivo são rejeitadas?**
`IS NUMERIC` falha em campos numéricos com espaços ou letras. Assim dados corrompidos nunca chegam ao banco.

**O que acontece se exportar duas vezes?**
O arquivo é apagado e recriado, então o resultado é sempre uma cópia fiel do banco naquele momento, sem duplicar.

**Por que o código do produto não pode ser alterado na alteração?**
É a chave primária; mudá-la equivale a criar outro registro. A tela mostra o código só para leitura (`FROM`).

**Por que usar `SCREEN SECTION`?**
Declara a tela uma vez (posição, texto, campos) e reaproveita; separa a apresentação da lógica. A listagem usa `DISPLAY ... AT LINE` porque o número de linhas é dinâmico.

**Diferença entre `USING` e `FROM` numa tela?**
`USING` exibe e aceita digitação; `FROM` só exibe.

**Como o programa é compilado?**
`cobc -x -o produtos.exe PRODUTOS.cbl` gera o executável. Para rodar é preciso o PostgreSQL ativo e o `psql` no PATH (o `executar.bat` cuida disso).

## 8. Limitações para saber citar (se perguntarem)

- Usuário e senha do banco estão fixos no código (aceitável em trabalho acadêmico; em produção iriam para configuração externa).
- Cada comando abre uma conexão nova (mais lento que conexão persistente com SQL embutido).
- A consulta é só por chave primária, como pede o enunciado.
- Arquivos temporários `SQLOUT.TMP` e `SQLERR.TMP` são criados na pasta e apagados ao encerrar.
