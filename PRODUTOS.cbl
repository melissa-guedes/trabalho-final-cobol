       IDENTIFICATION DIVISION.
       PROGRAM-ID. PRODUTOS.

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SPECIAL-NAMES.
           DECIMAL-POINT IS COMMA.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ARQ-SEQ ASSIGN TO "PRODUTOS.TXT"
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS FS-SEQ.
           SELECT ARQ-IDX ASSIGN TO "PRODUTOS.IDX"
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS IDX-CODIGO
               ALTERNATE RECORD KEY IS IDX-NOME WITH DUPLICATES
               FILE STATUS IS FS-IDX.
           SELECT ARQ-SQL ASSIGN TO "SQLOUT.TMP"
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS FS-SQL.
           SELECT ARQ-ERR ASSIGN TO "SQLERR.TMP"
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS FS-ERR.

       DATA DIVISION.
       FILE SECTION.
       FD  ARQ-SEQ.
       01  REG-SEQ.
           05 SEQ-CODIGO          PIC 9(06).
           05 SEQ-NOME            PIC X(30).
           05 SEQ-CATEGORIA       PIC X(15).
           05 SEQ-PRECO           PIC 9(06)V99.
           05 SEQ-QTDE            PIC 9(05).

       FD  ARQ-IDX.
       01  REG-IDX.
           05 IDX-CODIGO          PIC 9(06).
           05 IDX-NOME            PIC X(30).
           05 IDX-CATEGORIA       PIC X(15).
           05 IDX-PRECO           PIC 9(06)V99.
           05 IDX-QTDE            PIC 9(05).

       FD  ARQ-SQL.
       01  REG-SQL                PIC X(200).

       FD  ARQ-ERR.
       01  REG-ERR                PIC X(200).

       WORKING-STORAGE SECTION.
       01  FS-SEQ                 PIC X(02).
       01  FS-IDX                 PIC X(02).
       01  FS-SQL                 PIC X(02).
       01  FS-ERR                 PIC X(02).
       01  WS-OPCAO               PIC 9 VALUE 0.
       01  WS-FIM                 PIC X VALUE "N".
       01  WS-VALIDO              PIC X VALUE "N".
       01  WS-EXISTE              PIC X VALUE "N".
       01  WS-ACHOU               PIC X VALUE "N".
       01  WS-SQL-OK              PIC X VALUE "N".
       01  WS-TEM-LINHA           PIC X VALUE "N".
       01  WS-CONFIRMA            PIC X VALUE SPACE.
       01  WS-PAUSA               PIC X VALUE SPACE.
       01  WS-MSG                 PIC X(60) VALUE SPACES.
       01  WS-TITULO              PIC X(30) VALUE SPACES.
       01  WS-CONT-OK             PIC 9(06) VALUE 0.
       01  WS-CONT-REJ            PIC 9(06) VALUE 0.
       01  WS-CONT-EXP            PIC 9(06) VALUE 0.
       01  WS-CONT-ERR            PIC 9(06) VALUE 0.
       01  WS-TOTAL               PIC 9(06) VALUE 0.
       01  WS-LINHA               PIC 99 VALUE 0.
       01  WS-NUM-ED              PIC ZZZ.ZZ9.
       01  WS-PRECO-LISTA         PIC ZZZ.ZZ9,99.
       01  WS-ARQ-IDX-NOME        PIC X(12) VALUE "PRODUTOS.IDX".
       01  WS-ARQ-OUT-NOME        PIC X(10) VALUE "SQLOUT.TMP".
       01  WS-ARQ-ERR-NOME        PIC X(10) VALUE "SQLERR.TMP".

       01  WS-DB-HOST             PIC X(30) VALUE "localhost".
       01  WS-DB-PORT             PIC X(05) VALUE "5432".
       01  WS-DB-NAME             PIC X(30) VALUE "produtosdb".
       01  WS-DB-USER             PIC X(30) VALUE "postgres".
       01  WS-DB-PASS             PIC X(30) VALUE "mel31".

       01  WS-ASPAS               PIC X VALUE '"'.
       01  WS-PROIBIDOS           PIC X(11)
                                  VALUE X"22277C25263C3E5E245C60".
       01  WS-BRANCOS             PIC X(11) VALUE SPACES.
       01  WS-PSQL                PIC X(200) VALUE SPACES.
       01  WS-SQL                 PIC X(500) VALUE SPACES.
       01  WS-CMD                 PIC X(800) VALUE SPACES.
       01  WS-RC                  PIC S9(09) BINARY VALUE 0.
       01  WS-CENTAVOS            PIC 9(08) VALUE 0.

       01  WS-CAMPOS-TEXTO.
           05 WS-T-COD            PIC X(10).
           05 WS-T-NOME           PIC X(60).
           05 WS-T-CAT            PIC X(40).
           05 WS-T-PRECO          PIC X(15).
           05 WS-T-QTDE           PIC X(15).
           05 WS-P-INT-TXT        PIC X(10).
           05 WS-P-DEC-TXT        PIC X(10).

       01  WS-PRODUTO.
           05 WS-CODIGO           PIC 9(06).
           05 WS-NOME             PIC X(30).
           05 WS-CATEGORIA        PIC X(15).
           05 WS-PRECO            PIC 9(06)V99.
           05 WS-PRECO-ED         PIC 9(06),99.
           05 WS-QTDE             PIC 9(05).

       SCREEN SECTION.
       01  SC-LIMPA.
           05 BLANK SCREEN.

       01  SC-MENU.
           05 LINE 2 COLUMN 5 VALUE "CADASTRO DE PRODUTOS" HIGHLIGHT.
           05 LINE 4 COLUMN 5
              VALUE "1 - Importar registros de arquivo sequencial".
           05 LINE 5 COLUMN 5 VALUE "2 - Incluir registro no B.D.R.".
           05 LINE 6 COLUMN 5 VALUE "3 - Consultar registro no B.D.R.".
           05 LINE 7 COLUMN 5 VALUE "4 - Alterar registro no B.D.R.".
           05 LINE 8 COLUMN 5 VALUE "5 - Excluir registro no B.D.R.".
           05 LINE 9 COLUMN 5
              VALUE "6 - Exportar registros para arquivo indexado".
           05 LINE 10 COLUMN 5
              VALUE "7 - Listar todos os registros do arquivo indexado".
           05 LINE 11 COLUMN 5 VALUE "8 - Encerrar o sistema".
           05 LINE 13 COLUMN 5 VALUE "Opcao: ".
           05 LINE 13 COLUMN 12 PIC 9 USING WS-OPCAO.

       01  SC-CHAVE.
           05 LINE 2 COLUMN 5 PIC X(30) FROM WS-TITULO HIGHLIGHT.
           05 LINE 5 COLUMN 5 VALUE "Codigo.....: ".
           05 LINE 5 COLUMN 18 PIC 9(06) USING WS-CODIGO.

       01  SC-INCLUSAO.
           05 LINE 2 COLUMN 5 VALUE "INCLUSAO DE PRODUTO" HIGHLIGHT.
           05 LINE 5 COLUMN 5 VALUE "Codigo.....: ".
           05 LINE 5 COLUMN 18 PIC 9(06) USING WS-CODIGO.
           05 LINE 6 COLUMN 5 VALUE "Nome.......: ".
           05 LINE 6 COLUMN 18 PIC X(30) USING WS-NOME.
           05 LINE 7 COLUMN 5 VALUE "Categoria..: ".
           05 LINE 7 COLUMN 18 PIC X(15) USING WS-CATEGORIA.
           05 LINE 8 COLUMN 5 VALUE "Preco.......: ".
           05 LINE 8 COLUMN 18 PIC 9(06),99 USING WS-PRECO-ED.
           05 LINE 9 COLUMN 5 VALUE "Quantidade.: ".
           05 LINE 9 COLUMN 18 PIC 9(05) USING WS-QTDE.

       01  SC-ALTERACAO.
           05 LINE 2 COLUMN 5 VALUE "ALTERACAO DE PRODUTO" HIGHLIGHT.
           05 LINE 5 COLUMN 5 VALUE "Codigo.....: ".
           05 LINE 5 COLUMN 18 PIC 9(06) FROM WS-CODIGO.
           05 LINE 6 COLUMN 5 VALUE "Nome.......: ".
           05 LINE 6 COLUMN 18 PIC X(30) USING WS-NOME.
           05 LINE 7 COLUMN 5 VALUE "Categoria..: ".
           05 LINE 7 COLUMN 18 PIC X(15) USING WS-CATEGORIA.
           05 LINE 8 COLUMN 5 VALUE "Preco.......: ".
           05 LINE 8 COLUMN 18 PIC 9(06),99 USING WS-PRECO-ED.
           05 LINE 9 COLUMN 5 VALUE "Quantidade.: ".
           05 LINE 9 COLUMN 18 PIC 9(05) USING WS-QTDE.

       01  SC-SAIDA.
           05 LINE 2 COLUMN 5 PIC X(30) FROM WS-TITULO HIGHLIGHT.
           05 LINE 5 COLUMN 5 VALUE "Codigo.....: ".
           05 LINE 5 COLUMN 18 PIC 9(06) FROM WS-CODIGO.
           05 LINE 6 COLUMN 5 VALUE "Nome.......: ".
           05 LINE 6 COLUMN 18 PIC X(30) FROM WS-NOME.
           05 LINE 7 COLUMN 5 VALUE "Categoria..: ".
           05 LINE 7 COLUMN 18 PIC X(15) FROM WS-CATEGORIA.
           05 LINE 8 COLUMN 5 VALUE "Preco.......: ".
           05 LINE 8 COLUMN 18 PIC ZZZ.ZZ9,99 FROM WS-PRECO.
           05 LINE 9 COLUMN 5 VALUE "Quantidade.: ".
           05 LINE 9 COLUMN 18 PIC 9(05) FROM WS-QTDE.

       PROCEDURE DIVISION.
       0000-PRINCIPAL.
           PERFORM 1000-CONECTAR
           PERFORM 1100-CRIAR-TABELA
           PERFORM 2000-MENU UNTIL WS-OPCAO = 8
           PERFORM 1200-ENCERRAR
           STOP RUN.

       1000-CONECTAR.
           SET ENVIRONMENT "PGPASSWORD" TO WS-DB-PASS
           MOVE SPACES TO WS-PSQL
           STRING "psql -h " DELIMITED BY SIZE
                  FUNCTION TRIM(WS-DB-HOST) DELIMITED BY SIZE
                  " -p " DELIMITED BY SIZE
                  FUNCTION TRIM(WS-DB-PORT) DELIMITED BY SIZE
                  " -U " DELIMITED BY SIZE
                  FUNCTION TRIM(WS-DB-USER) DELIMITED BY SIZE
                  " -d " DELIMITED BY SIZE
                  FUNCTION TRIM(WS-DB-NAME) DELIMITED BY SIZE
                  " -q -t -A -F " DELIMITED BY SIZE
                  WS-ASPAS DELIMITED BY SIZE
                  "|" DELIMITED BY SIZE
                  WS-ASPAS DELIMITED BY SIZE
                  INTO WS-PSQL
           END-STRING
           MOVE "SELECT 1" TO WS-SQL
           PERFORM 9600-EXECUTAR-SQL
           IF WS-SQL-OK = "N"
               DISPLAY "Falha ao conectar no banco de dados."
               OPEN INPUT ARQ-ERR
               IF FS-ERR = "00"
                   READ ARQ-ERR
                       AT END CONTINUE
                       NOT AT END DISPLAY REG-ERR
                   END-READ
                   CLOSE ARQ-ERR
               END-IF
               STOP RUN
           END-IF.

       1100-CRIAR-TABELA.
           MOVE SPACES TO WS-SQL
           STRING "CREATE TABLE IF NOT EXISTS produtos ("
                  DELIMITED BY SIZE
                  "codigo INTEGER PRIMARY KEY, "
                  DELIMITED BY SIZE
                  "nome VARCHAR(30) NOT NULL, "
                  DELIMITED BY SIZE
                  "categoria VARCHAR(15) NOT NULL, "
                  DELIMITED BY SIZE
                  "preco NUMERIC(8,2) NOT NULL CHECK (preco >= 0), "
                  DELIMITED BY SIZE
                  "quantidade INTEGER NOT NULL "
                  DELIMITED BY SIZE
                  "CHECK (quantidade >= 0))"
                  DELIMITED BY SIZE
                  INTO WS-SQL
           END-STRING
           PERFORM 9600-EXECUTAR-SQL
           IF WS-SQL-OK = "N"
               DISPLAY "Falha ao criar a tabela produtos."
               STOP RUN
           END-IF.

       1200-ENCERRAR.
           CALL "CBL_DELETE_FILE" USING WS-ARQ-OUT-NOME
           CALL "CBL_DELETE_FILE" USING WS-ARQ-ERR-NOME
           DISPLAY SC-LIMPA
           DISPLAY "Sistema encerrado." AT LINE 2 COLUMN 5.

       2000-MENU.
           MOVE 0 TO WS-OPCAO
           DISPLAY SC-LIMPA
           DISPLAY SC-MENU
           ACCEPT SC-MENU
           EVALUATE WS-OPCAO
               WHEN 1
                   PERFORM 3000-IMPORTAR
               WHEN 2
                   PERFORM 4000-INCLUIR
               WHEN 3
                   PERFORM 5000-CONSULTAR
               WHEN 4
                   PERFORM 6000-ALTERAR
               WHEN 5
                   PERFORM 7000-EXCLUIR
               WHEN 6
                   PERFORM 8000-EXPORTAR
               WHEN 7
                   PERFORM 8500-LISTAR-INDEXADO
               WHEN 8
                   CONTINUE
               WHEN OTHER
                   MOVE "Opcao invalida." TO WS-MSG
                   PERFORM 9000-MOSTRAR-MSG
           END-EVALUATE.

       3000-IMPORTAR.
           MOVE 0 TO WS-CONT-OK
           MOVE 0 TO WS-CONT-REJ
           MOVE "N" TO WS-FIM
           DISPLAY SC-LIMPA
           OPEN INPUT ARQ-SEQ
           IF FS-SEQ NOT = "00"
               MOVE "Arquivo PRODUTOS.TXT nao encontrado." TO WS-MSG
               PERFORM 9000-MOSTRAR-MSG
           ELSE
               DISPLAY "Importando, aguarde..." AT LINE 5 COLUMN 5
               PERFORM UNTIL WS-FIM = "S"
                   READ ARQ-SEQ
                       AT END
                           MOVE "S" TO WS-FIM
                       NOT AT END
                           PERFORM 3100-PROCESSAR-LINHA
                   END-READ
               END-PERFORM
               CLOSE ARQ-SEQ
               PERFORM 3200-MOSTRAR-IMPORTACAO
           END-IF.

       3100-PROCESSAR-LINHA.
           IF REG-SEQ NOT = SPACES
               PERFORM 3110-VALIDAR-LINHA
               IF WS-VALIDO = "S"
                   MOVE SEQ-CODIGO TO WS-CODIGO
                   MOVE SEQ-NOME TO WS-NOME
                   MOVE SEQ-CATEGORIA TO WS-CATEGORIA
                   MOVE SEQ-PRECO TO WS-PRECO
                   MOVE SEQ-QTDE TO WS-QTDE
                   PERFORM 9100-VERIFICAR-EXISTE
                   IF WS-EXISTE = "N"
                       PERFORM 9200-INSERIR
                       IF WS-SQL-OK = "S"
                           ADD 1 TO WS-CONT-OK
                       ELSE
                           ADD 1 TO WS-CONT-REJ
                       END-IF
                   ELSE
                       ADD 1 TO WS-CONT-REJ
                   END-IF
               ELSE
                   ADD 1 TO WS-CONT-REJ
               END-IF
           END-IF.

       3110-VALIDAR-LINHA.
           MOVE "N" TO WS-VALIDO
           IF SEQ-CODIGO IS NUMERIC
              AND SEQ-PRECO IS NUMERIC
              AND SEQ-QTDE IS NUMERIC
               IF SEQ-CODIGO > 0 AND SEQ-NOME NOT = SPACES
                   MOVE "S" TO WS-VALIDO
               END-IF
           END-IF.

       3200-MOSTRAR-IMPORTACAO.
           DISPLAY SC-LIMPA
           DISPLAY "IMPORTACAO CONCLUIDA" AT LINE 2 COLUMN 5
               WITH HIGHLIGHT
           MOVE WS-CONT-OK TO WS-NUM-ED
           DISPLAY "Registros importados..: " AT LINE 5 COLUMN 5
           DISPLAY WS-NUM-ED AT LINE 5 COLUMN 30
           MOVE WS-CONT-REJ TO WS-NUM-ED
           DISPLAY "Registros rejeitados..: " AT LINE 6 COLUMN 5
           DISPLAY WS-NUM-ED AT LINE 6 COLUMN 30
           PERFORM 9010-PAUSA.

       4000-INCLUIR.
           INITIALIZE WS-PRODUTO
           DISPLAY SC-LIMPA
           DISPLAY SC-INCLUSAO
           ACCEPT SC-INCLUSAO
           MOVE WS-PRECO-ED TO WS-PRECO
           IF WS-CODIGO = 0 OR WS-NOME = SPACES
               MOVE "Codigo e nome sao obrigatorios." TO WS-MSG
           ELSE
               PERFORM 9100-VERIFICAR-EXISTE
               EVALUATE WS-EXISTE
                   WHEN "S"
                       MOVE "Ja existe produto com este codigo."
                           TO WS-MSG
                   WHEN "E"
                       MOVE "Erro ao consultar o banco." TO WS-MSG
                   WHEN OTHER
                       PERFORM 9200-INSERIR
                       IF WS-SQL-OK = "S"
                           MOVE "Produto incluido com sucesso."
                               TO WS-MSG
                       ELSE
                           MOVE "Erro ao incluir o produto." TO WS-MSG
                       END-IF
               END-EVALUATE
           END-IF
           PERFORM 9000-MOSTRAR-MSG.

       5000-CONSULTAR.
           INITIALIZE WS-PRODUTO
           MOVE "CONSULTA DE PRODUTO" TO WS-TITULO
           DISPLAY SC-LIMPA
           DISPLAY SC-CHAVE
           ACCEPT SC-CHAVE
           PERFORM 9300-BUSCAR
           EVALUATE WS-ACHOU
               WHEN "S"
                   DISPLAY SC-LIMPA
                   DISPLAY SC-SAIDA
                   MOVE "Registro encontrado." TO WS-MSG
               WHEN "N"
                   MOVE "Produto nao encontrado." TO WS-MSG
               WHEN OTHER
                   MOVE "Erro ao consultar o banco." TO WS-MSG
           END-EVALUATE
           PERFORM 9000-MOSTRAR-MSG.

       6000-ALTERAR.
           INITIALIZE WS-PRODUTO
           MOVE "ALTERACAO DE PRODUTO" TO WS-TITULO
           DISPLAY SC-LIMPA
           DISPLAY SC-CHAVE
           ACCEPT SC-CHAVE
           PERFORM 9300-BUSCAR
           EVALUATE WS-ACHOU
               WHEN "S"
                   MOVE WS-PRECO TO WS-PRECO-ED
                   DISPLAY SC-LIMPA
                   DISPLAY SC-ALTERACAO
                   ACCEPT SC-ALTERACAO
                   MOVE WS-PRECO-ED TO WS-PRECO
                   IF WS-NOME = SPACES
                       MOVE "O nome nao pode ficar em branco."
                           TO WS-MSG
                   ELSE
                       PERFORM 9400-ATUALIZAR
                       IF WS-SQL-OK = "S"
                           MOVE "Produto alterado com sucesso."
                               TO WS-MSG
                       ELSE
                           MOVE "Erro ao alterar o produto." TO WS-MSG
                       END-IF
                   END-IF
               WHEN "N"
                   MOVE "Produto nao encontrado." TO WS-MSG
               WHEN OTHER
                   MOVE "Erro ao consultar o banco." TO WS-MSG
           END-EVALUATE
           PERFORM 9000-MOSTRAR-MSG.

       7000-EXCLUIR.
           INITIALIZE WS-PRODUTO
           MOVE "EXCLUSAO DE PRODUTO" TO WS-TITULO
           DISPLAY SC-LIMPA
           DISPLAY SC-CHAVE
           ACCEPT SC-CHAVE
           PERFORM 9300-BUSCAR
           EVALUATE WS-ACHOU
               WHEN "S"
                   DISPLAY SC-LIMPA
                   DISPLAY SC-SAIDA
                   MOVE SPACE TO WS-CONFIRMA
                   DISPLAY "Confirma a exclusao (S/N)? "
                       AT LINE 14 COLUMN 5
                   ACCEPT WS-CONFIRMA AT LINE 14 COLUMN 32
                   IF WS-CONFIRMA = "S" OR WS-CONFIRMA = "s"
                       PERFORM 9500-EXCLUIR-REGISTRO
                       IF WS-SQL-OK = "S"
                           MOVE "Produto excluido com sucesso."
                               TO WS-MSG
                       ELSE
                           MOVE "Erro ao excluir o produto." TO WS-MSG
                       END-IF
                   ELSE
                       MOVE "Exclusao cancelada." TO WS-MSG
                   END-IF
               WHEN "N"
                   MOVE "Produto nao encontrado." TO WS-MSG
               WHEN OTHER
                   MOVE "Erro ao consultar o banco." TO WS-MSG
           END-EVALUATE
           PERFORM 9000-MOSTRAR-MSG.

       8000-EXPORTAR.
           MOVE 0 TO WS-CONT-EXP
           MOVE 0 TO WS-CONT-ERR
           MOVE "N" TO WS-FIM
           DISPLAY SC-LIMPA
           CALL "CBL_DELETE_FILE" USING WS-ARQ-IDX-NOME
           OPEN OUTPUT ARQ-IDX
           IF FS-IDX NOT = "00"
               MOVE "Erro ao criar o arquivo indexado." TO WS-MSG
               PERFORM 9000-MOSTRAR-MSG
           ELSE
               MOVE SPACES TO WS-SQL
               STRING "SELECT codigo,nome,categoria,preco,quantidade "
                      DELIMITED BY SIZE
                      "FROM produtos ORDER BY codigo"
                      DELIMITED BY SIZE
                      INTO WS-SQL
               END-STRING
               PERFORM 9600-EXECUTAR-SQL
               IF WS-SQL-OK = "N"
                   CLOSE ARQ-IDX
                   MOVE "Erro ao consultar o banco." TO WS-MSG
                   PERFORM 9000-MOSTRAR-MSG
               ELSE
                   PERFORM 8050-GRAVAR-INDEXADO
                   CLOSE ARQ-IDX
                   PERFORM 8200-MOSTRAR-EXPORTACAO
               END-IF
           END-IF.

       8050-GRAVAR-INDEXADO.
           OPEN INPUT ARQ-SQL
           IF FS-SQL NOT = "00"
               ADD 1 TO WS-CONT-ERR
           ELSE
               PERFORM UNTIL WS-FIM = "S"
                   READ ARQ-SQL
                       AT END
                           MOVE "S" TO WS-FIM
                       NOT AT END
                           PERFORM 8100-LER-E-GRAVAR
                   END-READ
               END-PERFORM
               CLOSE ARQ-SQL
           END-IF.

       8100-LER-E-GRAVAR.
           INSPECT REG-SQL REPLACING ALL X"0D" BY SPACE
           IF REG-SQL NOT = SPACES
               MOVE SPACES TO WS-CAMPOS-TEXTO
               UNSTRING REG-SQL DELIMITED BY "|"
                   INTO WS-T-COD WS-T-NOME WS-T-CAT
                        WS-T-PRECO WS-T-QTDE
               END-UNSTRING
               PERFORM 9800-CONVERTER-PRECO
               MOVE FUNCTION NUMVAL(WS-T-COD) TO IDX-CODIGO
               MOVE WS-T-NOME TO IDX-NOME
               MOVE WS-T-CAT TO IDX-CATEGORIA
               MOVE WS-PRECO TO IDX-PRECO
               MOVE FUNCTION NUMVAL(WS-T-QTDE) TO IDX-QTDE
               WRITE REG-IDX
               IF FS-IDX = "00" OR FS-IDX = "02"
                   ADD 1 TO WS-CONT-EXP
               ELSE
                   ADD 1 TO WS-CONT-ERR
               END-IF
           END-IF.

       8200-MOSTRAR-EXPORTACAO.
           DISPLAY SC-LIMPA
           DISPLAY "EXPORTACAO CONCLUIDA" AT LINE 2 COLUMN 5
               WITH HIGHLIGHT
           MOVE WS-CONT-EXP TO WS-NUM-ED
           DISPLAY "Registros exportados..: " AT LINE 5 COLUMN 5
           DISPLAY WS-NUM-ED AT LINE 5 COLUMN 30
           MOVE WS-CONT-ERR TO WS-NUM-ED
           DISPLAY "Registros com erro....: " AT LINE 6 COLUMN 5
           DISPLAY WS-NUM-ED AT LINE 6 COLUMN 30
           PERFORM 9010-PAUSA.

       8500-LISTAR-INDEXADO.
           MOVE 0 TO WS-TOTAL
           MOVE "N" TO WS-FIM
           OPEN INPUT ARQ-IDX
           IF FS-IDX NOT = "00"
               DISPLAY SC-LIMPA
               MOVE "Arquivo indexado inexistente. Exporte antes."
                   TO WS-MSG
               PERFORM 9000-MOSTRAR-MSG
           ELSE
               PERFORM 8600-CABECALHO-LISTA
               PERFORM UNTIL WS-FIM = "S"
                   READ ARQ-IDX NEXT RECORD
                       AT END
                           MOVE "S" TO WS-FIM
                       NOT AT END
                           PERFORM 8700-LINHA-LISTA
                   END-READ
               END-PERFORM
               CLOSE ARQ-IDX
               MOVE WS-TOTAL TO WS-NUM-ED
               DISPLAY "Total de registros: " AT LINE 22 COLUMN 5
               DISPLAY WS-NUM-ED AT LINE 22 COLUMN 26
               PERFORM 9010-PAUSA
           END-IF.

       8600-CABECALHO-LISTA.
           DISPLAY SC-LIMPA
           DISPLAY "LISTAGEM DO ARQUIVO INDEXADO" AT LINE 1 COLUMN 2
               WITH HIGHLIGHT
           DISPLAY "CODIGO" AT LINE 3 COLUMN 2
           DISPLAY "NOME" AT LINE 3 COLUMN 10
           DISPLAY "CATEGORIA" AT LINE 3 COLUMN 42
           DISPLAY "PRECO" AT LINE 3 COLUMN 59
           DISPLAY "QTDE" AT LINE 3 COLUMN 71
           MOVE 5 TO WS-LINHA.

       8700-LINHA-LISTA.
           IF WS-LINHA > 20
               PERFORM 9010-PAUSA
               PERFORM 8600-CABECALHO-LISTA
           END-IF
           MOVE IDX-PRECO TO WS-PRECO-LISTA
           DISPLAY IDX-CODIGO AT LINE WS-LINHA COLUMN 2
           DISPLAY IDX-NOME AT LINE WS-LINHA COLUMN 10
           DISPLAY IDX-CATEGORIA AT LINE WS-LINHA COLUMN 42
           DISPLAY WS-PRECO-LISTA AT LINE WS-LINHA COLUMN 59
           DISPLAY IDX-QTDE AT LINE WS-LINHA COLUMN 71
           ADD 1 TO WS-LINHA
           ADD 1 TO WS-TOTAL.

       9000-MOSTRAR-MSG.
           DISPLAY WS-MSG AT LINE 22 COLUMN 5 WITH HIGHLIGHT
           PERFORM 9010-PAUSA
           MOVE SPACES TO WS-MSG.

       9010-PAUSA.
           DISPLAY "Pressione ENTER para continuar" AT LINE 24 COLUMN 5
           ACCEPT WS-PAUSA AT LINE 24 COLUMN 40.

       9050-LIMPAR-TEXTO.
           INSPECT WS-NOME CONVERTING WS-PROIBIDOS TO WS-BRANCOS
           INSPECT WS-CATEGORIA CONVERTING WS-PROIBIDOS TO WS-BRANCOS.

       9100-VERIFICAR-EXISTE.
           MOVE SPACES TO WS-SQL
           STRING "SELECT COUNT(*) FROM produtos WHERE codigo = "
                  DELIMITED BY SIZE
                  WS-CODIGO DELIMITED BY SIZE
                  INTO WS-SQL
           END-STRING
           PERFORM 9600-EXECUTAR-SQL
           IF WS-SQL-OK = "N"
               MOVE "E" TO WS-EXISTE
           ELSE
               PERFORM 9700-LER-PRIMEIRA-LINHA
               IF WS-TEM-LINHA = "S"
                  AND FUNCTION NUMVAL(REG-SQL) > 0
                   MOVE "S" TO WS-EXISTE
               ELSE
                   MOVE "N" TO WS-EXISTE
               END-IF
           END-IF.

       9200-INSERIR.
           PERFORM 9050-LIMPAR-TEXTO
           COMPUTE WS-CENTAVOS = WS-PRECO * 100
           MOVE SPACES TO WS-SQL
           STRING "INSERT INTO produtos "
                  DELIMITED BY SIZE
                  "(codigo,nome,categoria,preco,quantidade) VALUES ("
                  DELIMITED BY SIZE
                  WS-CODIGO DELIMITED BY SIZE
                  ",'" DELIMITED BY SIZE
                  FUNCTION TRIM(WS-NOME) DELIMITED BY SIZE
                  "','" DELIMITED BY SIZE
                  FUNCTION TRIM(WS-CATEGORIA) DELIMITED BY SIZE
                  "'," DELIMITED BY SIZE
                  WS-CENTAVOS DELIMITED BY SIZE
                  "/100.0," DELIMITED BY SIZE
                  WS-QTDE DELIMITED BY SIZE
                  ")" DELIMITED BY SIZE
                  INTO WS-SQL
           END-STRING
           PERFORM 9600-EXECUTAR-SQL.

       9300-BUSCAR.
           MOVE SPACES TO WS-SQL
           STRING "SELECT nome,categoria,preco,quantidade "
                  DELIMITED BY SIZE
                  "FROM produtos WHERE codigo = "
                  DELIMITED BY SIZE
                  WS-CODIGO DELIMITED BY SIZE
                  INTO WS-SQL
           END-STRING
           PERFORM 9600-EXECUTAR-SQL
           IF WS-SQL-OK = "N"
               MOVE "E" TO WS-ACHOU
           ELSE
               PERFORM 9700-LER-PRIMEIRA-LINHA
               IF WS-TEM-LINHA = "S"
                   MOVE SPACES TO WS-CAMPOS-TEXTO
                   UNSTRING REG-SQL DELIMITED BY "|"
                       INTO WS-T-NOME WS-T-CAT WS-T-PRECO WS-T-QTDE
                   END-UNSTRING
                   PERFORM 9800-CONVERTER-PRECO
                   MOVE WS-T-NOME TO WS-NOME
                   MOVE WS-T-CAT TO WS-CATEGORIA
                   MOVE FUNCTION NUMVAL(WS-T-QTDE) TO WS-QTDE
                   MOVE "S" TO WS-ACHOU
               ELSE
                   MOVE "N" TO WS-ACHOU
               END-IF
           END-IF.

       9400-ATUALIZAR.
           PERFORM 9050-LIMPAR-TEXTO
           COMPUTE WS-CENTAVOS = WS-PRECO * 100
           MOVE SPACES TO WS-SQL
           STRING "UPDATE produtos SET nome = '"
                  DELIMITED BY SIZE
                  FUNCTION TRIM(WS-NOME) DELIMITED BY SIZE
                  "', categoria = '" DELIMITED BY SIZE
                  FUNCTION TRIM(WS-CATEGORIA) DELIMITED BY SIZE
                  "', preco = " DELIMITED BY SIZE
                  WS-CENTAVOS DELIMITED BY SIZE
                  "/100.0, quantidade = " DELIMITED BY SIZE
                  WS-QTDE DELIMITED BY SIZE
                  " WHERE codigo = " DELIMITED BY SIZE
                  WS-CODIGO DELIMITED BY SIZE
                  INTO WS-SQL
           END-STRING
           PERFORM 9600-EXECUTAR-SQL.

       9500-EXCLUIR-REGISTRO.
           MOVE SPACES TO WS-SQL
           STRING "DELETE FROM produtos WHERE codigo = "
                  DELIMITED BY SIZE
                  WS-CODIGO DELIMITED BY SIZE
                  INTO WS-SQL
           END-STRING
           PERFORM 9600-EXECUTAR-SQL.

       9600-EXECUTAR-SQL.
           CALL "CBL_DELETE_FILE" USING WS-ARQ-OUT-NOME
           CALL "CBL_DELETE_FILE" USING WS-ARQ-ERR-NOME
           MOVE SPACES TO WS-CMD
           STRING FUNCTION TRIM(WS-PSQL) DELIMITED BY SIZE
                  " -c " DELIMITED BY SIZE
                  WS-ASPAS DELIMITED BY SIZE
                  FUNCTION TRIM(WS-SQL) DELIMITED BY SIZE
                  WS-ASPAS DELIMITED BY SIZE
                  " > SQLOUT.TMP 2> SQLERR.TMP" DELIMITED BY SIZE
                  INTO WS-CMD
           END-STRING
           CALL "SYSTEM" USING WS-CMD RETURNING WS-RC
           IF WS-RC = 0
               MOVE "S" TO WS-SQL-OK
           ELSE
               MOVE "N" TO WS-SQL-OK
           END-IF.

       9700-LER-PRIMEIRA-LINHA.
           MOVE "N" TO WS-TEM-LINHA
           MOVE SPACES TO REG-SQL
           OPEN INPUT ARQ-SQL
           IF FS-SQL = "00"
               READ ARQ-SQL
                   AT END
                       CONTINUE
                   NOT AT END
                       MOVE "S" TO WS-TEM-LINHA
                       INSPECT REG-SQL REPLACING ALL X"0D" BY SPACE
               END-READ
               CLOSE ARQ-SQL
           END-IF.

       9800-CONVERTER-PRECO.
           MOVE SPACES TO WS-P-INT-TXT
           MOVE SPACES TO WS-P-DEC-TXT
           UNSTRING WS-T-PRECO DELIMITED BY "." OR " "
               INTO WS-P-INT-TXT WS-P-DEC-TXT
           END-UNSTRING
           COMPUTE WS-PRECO = FUNCTION NUMVAL(WS-P-INT-TXT)
               + FUNCTION NUMVAL(WS-P-DEC-TXT) / 100.
