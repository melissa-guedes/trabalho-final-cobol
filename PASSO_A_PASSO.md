# Como rodar o sistema PRODUTOS no Windows (OpenCobolIDE + PostgreSQL)

Ambiente: GnuCOBOL 2.0.0 que vem no OpenCobolIDE (`C:\Program Files (x86)\OpenCobolIDE\GnuCOBOL`) e banco PostgreSQL.

## Arquivos da pasta

| Arquivo | Função |
|---|---|
| `PRODUTOS.cbl` | Programa COBOL completo |
| `PRODUTOS.TXT` | Arquivo sequencial de exemplo (entrada da opção 1) |
| `compilar.bat` | Compila o programa (gera `produtos.exe`) |
| `executar.bat` | Ajusta o PATH e executa o programa |

## Como o sistema fala com o banco

O GnuCOBOL 2.0.0 não tem precompilador de SQL (`EXEC SQL`). Por isso o programa monta comandos SQL, que o próprio COBOL envia ao PostgreSQL pelo cliente de linha de comando `psql`, chamado com `CALL "SYSTEM"`. O banco executa o SQL de verdade (chave primária, restrições, `INSERT`, `SELECT`, `UPDATE`, `DELETE`); o COBOL só envia o comando e lê o resultado. Não precisa instalar nenhuma biblioteca extra.

**O que foi testado:** rodei todos os comandos SQL do programa em um PostgreSQL 16 real e conferi o formato do resultado que o COBOL lê. **O que não foi testado:** não consegui compilar o COBOL aqui. Compile e teste o quanto antes, e se der erro me mande a mensagem.

## Passo 1: instalar o PostgreSQL

1. Baixe o instalador gráfico para Windows em postgresql.org (EDB) e instale com as opções padrão (versão 64 bits está bem).
2. Guarde a **senha** do usuário `postgres` que você definir. A porta padrão é 5432.
3. Abra o **SQL Shell (psql)** (instalado junto), aceite os padrões, digite a senha e rode:

```
CREATE DATABASE produtosdb;
```

A tabela `produtos` é criada pelo programa na primeira execução.

## Passo 2: ajustar o que depende da sua máquina

1. **Senha do banco:** em `PRODUTOS.cbl`, procure a linha `WS-DB-PASS` (perto do começo da WORKING-STORAGE) e troque `postgres` pela senha que você definiu. Se mudou usuário, porta ou nome do banco, altere também `WS-DB-USER`, `WS-DB-PORT` e `WS-DB-NAME`. Não reformate o arquivo: ele é de formato fixo (colunas 8 a 72).
2. **Pasta do PostgreSQL:** em `executar.bat`, a linha `PGBIN` aponta para `C:\Program Files\PostgreSQL\16\bin`. Se sua versão for outra (15, 17...), ajuste o número. Confira que existe o `psql.exe` nessa pasta.
3. **Pasta do compilador:** `compilar.bat` e `executar.bat` já usam `C:\Program Files (x86)\OpenCobolIDE\GnuCOBOL`, que é onde você instalou.

## Passo 3: compilar

Abra o Prompt de Comando na pasta do projeto (onde estão os arquivos) e rode:

```
compilar.bat
```

Se aparecer "Compilado com sucesso", existe um `produtos.exe` na pasta.

## Passo 4: executar

```
executar.bat
```

Use uma janela de pelo menos 80 colunas por 24 linhas.

## Roteiro de teste (bom para ensaiar a apresentação)

1. Opção 1: importa `PRODUTOS.TXT`. Esperado: **7 importados e 3 rejeitados** (1 código duplicado e 2 linhas mal formadas). Demora alguns segundos, pois cada registro faz chamadas ao banco.
2. Opção 1 de novo: rejeita todos os válidos, pois já existem.
3. Opção 2: incluir um produto novo (código 10).
4. Opção 3: consultar o 10, depois um código inexistente (99) para ver a mensagem.
5. Opção 4: alterar o preço do 10 e consultar de novo.
6. Opção 5: excluir o 10 respondendo `N` (cancela) e depois `S`.
7. Opção 6: exportar para `PRODUTOS.IDX`.
8. Opção 7: listar o arquivo indexado.
9. Opção 8: encerrar.

Para conferir direto no banco, no SQL Shell (psql), conectado ao `produtosdb`:

```
SELECT * FROM produtos ORDER BY codigo;
```

## Formato do arquivo PRODUTOS.TXT

Colunas fixas, 64 caracteres por linha:

| Campo | Posição | Tamanho |
|---|---|---|
| Código | 1-6 | 6 dígitos |
| Nome | 7-36 | 30 caracteres |
| Categoria | 37-51 | 15 caracteres |
| Preço | 52-59 | 8 dígitos, sem vírgula (os 2 últimos são centavos) |
| Quantidade | 60-64 | 5 dígitos |

Exemplo: `000001Teclado Mecanico              Perifericos    0002499000035` é o produto 1, preço 249,90, quantidade 35.

## Arquivos temporários

Durante o uso, o programa cria `SQLOUT.TMP` (resultado do último comando) e `SQLERR.TMP` (mensagem de erro do último comando) na pasta. Ao encerrar pela opção 8 eles são apagados. Se o programa falhar, abra o `SQLERR.TMP` para ver o motivo.

## Problemas comuns

- **`cobc` dá erro de arquivo de configuração, gcc ou cabeçalhos (.h):** o OpenCobolIDE guarda o compilador em outra estrutura de pastas. Me mande a mensagem completa.
- **"Falha ao conectar no banco de dados." e uma mensagem em seguida:**
  - "psql não é reconhecido": o `PGBIN` do `executar.bat` está errado. Rode sempre pelo `executar.bat`.
  - "password authentication failed": a senha em `WS-DB-PASS` não é a do usuário `postgres`.
  - "database ... does not exist": falta criar o banco `produtosdb` (Passo 1).
  - "connection refused": o serviço do PostgreSQL não está iniciado.
- **Erro ao compilar uma tela (SCREEN SECTION), principalmente no campo de preço:** me mande a mensagem. O GnuCOBOL 2.0.0 é antigo e eu ajusto.
- **Tela bagunçada:** janela pequena demais.

## Ambiente da apresentação

O enunciado diz que a apresentação pode ser nos computadores do laboratório (Windows) ou no seu. No seu computador, deixe tudo instalado, o banco criado e o programa já compilado e testado. Se for no laboratório, vale perguntar ao professor qual compilador e banco existem lá, porque só o PostgreSQL e o `executar.bat` precisariam ser ajustados.
