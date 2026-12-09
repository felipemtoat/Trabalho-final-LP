# Interpretador do Lambda Cálculo Tipado com Listas

**Integrantes:** _(preencher: Nome A, Nome B)_

Trabalho final de Linguagens de Programação (UFFS). Interpretador de um lambda cálculo simplesmente tipado, escrito em Haskell, com parser gerado pelo **Happy**. A funcionalidade nova, vinda de outras linguagens, é **Listas** (como em Haskell, OCaml e Lisp).

---

## 1. Funcionalidade escolhida: Listas

| Construção | Sintaxe | Significado | Inspirado em |
|---|---|---|---|
| Tipo lista | `[T]` | lista de elementos do tipo `T` | `[Int]` do Haskell |
| Lista vazia | `nil[T]` | lista vazia de elementos `T` | `[]` do Haskell, `nil[T]` do livro TAPL |
| Construtor | `cons(e1, e2)` | coloca `e1` na frente da lista `e2` | `:` do Haskell, `::` do OCaml |
| Teste de vazia | `isnil(e)` | `true` se a lista é vazia | `null` do Haskell |
| Cabeça | `head(e)` | primeiro elemento | `head` do Haskell |
| Cauda | `tail(e)` | lista sem o primeiro elemento | `tail` do Haskell |

**Por que listas:** são a estrutura de dados mais básica das linguagens funcionais e exigem mexer em todas as camadas do interpretador. Além de expressões novas, criam um **tipo novo parametrizado** (`[T]`), o que testa de verdade o verificador de tipos.

**Decisões de projeto:**
- **`nil` carrega o tipo** (`nil[Int]`): a linguagem é simplesmente tipada e não tem inferência; sem o tipo, o verificador não teria como saber o tipo da lista vazia. É a solução do livro *Types and Programming Languages* (Pierce, seção 11.12).
- **`cons(a, b)` com parênteses e vírgula**, em vez de um operador infixo como `::`: toda regra nova começa com uma palavra reservada e termina em `)` ou `]`, então não cria conflitos com a aplicação `f x` (que não tem operador). O Happy gera o parser com **zero conflitos**.

### Sintaxe da base

| Construção | Sintaxe | Exemplo |
|---|---|---|
| Aritmética | `+`, `-`, `*` | `2 * 3 + 1` |
| Booleanos | `true`, `false`, `&&`, `\|\|`, `not` | `not true \|\| false` |
| Relacionais | `==`, `>`, `<` (não associativos) | `3 > 2` |
| If | `if c then a else b` | `if 3 > 2 then 1 else 0` |
| Lambda | `\x : T -> e` | `\x : Int -> x + 1` |
| Aplicação | `f x` | `(\x : Int -> x + 1) 41` |
| Tipo função | `(T1 -> T2)`, sempre entre parênteses | `\f : (Int -> Int) -> f 3` |
| Let | `let x = e1 in e2` | `let x = 5 in x * 2` |
| Tipos base | `Int`, `Bool` | |

---

## 2. Como rodar

Requisitos: GHC e Happy (`cabal install happy`, com `~/.cabal/bin` no `PATH`).

```bash
happy Parser.y
```

```bash
runghc Main.hs < exemplos/09_let_lista.lc
```

Rodar todos os exemplos de uma vez:

```bash
./rodar_exemplos.sh
```

Ver a avaliação passo a passo (semântica small-step):

```bash
ghc -e 'mapM_ print (execute (typecheck (parser (lexer "let l = cons(10, cons(20, nil[Int])) in head(l) + head(tail(l))"))))' Main.hs
```

```
Let "l" (Cons (Num 10) (Cons (Num 20) (Nil TInt))) (Sum (Head (Var "l")) (Head (Tail (Var "l"))))
Sum (Head (Cons (Num 10) (Cons (Num 20) (Nil TInt)))) (Head (Tail (Cons (Num 10) (Cons (Num 20) (Nil TInt)))))
Sum (Num 10) (Head (Tail (Cons (Num 10) (Cons (Num 20) (Nil TInt)))))
Sum (Num 10) (Head (Cons (Num 20) (Nil TInt)))
Sum (Num 10) (Num 20)
Num 30
```

Verificar que a gramática não tem conflitos (a saída deve ser vazia):

```bash
happy Parser.y -i && grep -i conflict Parser.info
```

Pipeline (`Main.hs`): `print . eval . typecheck . parser . lexer` — texto → tokens → AST → verificação de tipos → avaliação.

---

## 3. O que mudou em cada arquivo

### Parte A — completar a base

A versão base só executava aritmética com `+`, `*` e parênteses.

| Arquivo | Mudança |
|---|---|
| `Lexer.hs` | Tokens de `-`, `&&`, `\|\|`, `not`, `==`, `>`, `<`, `true`, `false`, `if/then/else`, `\`, `:`, `->`, `let`, `in`, `=`, `Int`, `Bool` e variáveis. Símbolos de dois caracteres antes dos de um (`->` antes de `-`, `==` antes de `=`). Nova função `lexKw` para palavras reservadas, com o caso de variável por último. AST ganhou `Sub`, `And`, `Or`, `Not`, `Gt`, `Lt`, `Let`. |
| `Parser.y` | Gramática em camadas, uma por nível de precedência: `Exp` (lambda, `let`, `if`) → `OrExp` → `AndExp` → `RelExp` → `ArExp` → `Term` → `Unary` → `AppExp` → `Atom`. Produção `Type`. |
| `TypeChecker.hs` | Auxiliar `binOp` para operadores binários; casos de `Mult`, `Sub`, `And`, `Or`, `Not`, `Gt`, `Lt` e `Let`. |
| `Interpreter.hs` | `isValue`; `subst` e `step` para os novos construtores (`&&`/`\|\|` com curto-circuito); `eval = last . execute`, que devolve qualquer valor (não só `Int`). |

### Parte B — Listas

| Arquivo | Mudança |
|---|---|
| `Lexer.hs` | Tokens `TokNil`, `TokCons`, `TokIsNil`, `TokHead`, `TokTail`, `TokOpenBracket`, `TokCloseBracket`, `TokComma`. Tipo `TList Ty`; expressões `Nil Ty`, `Cons`, `IsNil`, `Head`, `Tail`. |
| `Parser.y` | Regras de lista em `Atom` (`nil '[' Type ']'`, `cons '(' Exp ',' Exp ')'`, `isnil/head/tail '(' Exp ')'`) e tipo `'[' Type ']'`. |
| `TypeChecker.hs` | Regras T-Nil, T-Cons, T-IsNil, T-Head, T-Tail. |
| `Interpreter.hs` | Listas como valores em `isValue`; casos de `subst`; `step` para `cons`, `isnil`, `head`, `tail`. |

O histórico git mostra cada etapa, marcada com tags: `git diff versao-base parte-a` (base) e `git diff parte-a parte-b` (listas).

---

## 4. Regras de tipagem

```
                         Γ ⊢ e1 : T    Γ ⊢ e2 : [T]            Γ ⊢ e : [T]
──────────────── T-Nil   ──────────────────────────── T-Cons   ─────────────────── T-IsNil
Γ ⊢ nil[T] : [T]           Γ ⊢ cons(e1, e2) : [T]              Γ ⊢ isnil(e) : Bool

   Γ ⊢ e : [T]                   Γ ⊢ e : [T]
──────────────── T-Head      ───────────────────── T-Tail
Γ ⊢ head(e) : T              Γ ⊢ tail(e) : [T]
```

Garante listas **homogêneas**: `cons(true, nil[Int])`, `head(5)` e `cons(1, 2)` são rejeitados antes de executar. Não garante que `head`/`tail` recebam lista não vazia: `head(nil[Int])` é bem tipado (`Int`), mas falha na execução, como `head []` no Haskell.

## 5. Regras de avaliação (small-step)

Uma lista é **valor** quando é `nil[T]` ou `cons(v1, v2)` com `v1` e `v2` valores.

```
isnil(nil[T])        → true                         (E-IsNilNil)
isnil(cons(v1, v2))  → false                        (E-IsNilCons)
head(cons(v1, v2))   → v1                           (E-HeadCons)
tail(cons(v1, v2))   → v2                           (E-TailCons)
e1 → e1'  ⟹  cons(e1, e2) → cons(e1', e2)          (E-Cons1)
e2 → e2'  ⟹  cons(v1, e2) → cons(v1, e2')          (E-Cons2)
e → e'    ⟹  isnil(e) → isnil(e'), head(e) → head(e'), tail(e) → tail(e')
```

---

## 6. Exemplos (`exemplos/`)

| Arquivo | Conteúdo | Saída |
|---|---|---|
| `01_aritmetica.lc` | `2 * 3 + 1` | `Num 7` |
| `02_bool_relacional.lc` | `if 3 > 2 && true then 1 else 0` | `Num 1` |
| `03_not_or_sub.lc` | `not true \|\| 5 - 7 < 0` | `Boolean True` |
| `04_lambda_let.lc` | `let dobro = \x : Int -> x * 2 in dobro 21` | `Num 42` |
| `05_lista.lc` | `cons(1, cons(2, cons(3, nil[Int])))` | `Cons (Num 1) (Cons (Num 2) (Cons (Num 3) (Nil TInt)))` |
| `06_head.lc` | `head(cons(10, cons(20, nil[Int])))` | `Num 10` |
| `07_tail.lc` | `tail(cons(10, cons(20, nil[Int])))` | `Cons (Num 20) (Nil TInt)` |
| `08_isnil.lc` | `isnil(tail(cons(1, nil[Int])))` | `Boolean True` |
| `09_let_lista.lc` | `let l = cons(10, cons(20, nil[Int])) in head(l) + head(tail(l))` | `Num 30` |
| `10_lambda_lista.lc` | `(\l : [Int] -> if isnil(l) then 0 else head(l)) cons(5, nil[Int])` | `Num 5` |
| `11_funcao_retorna_lista.lc` | `let f = \l : [Int] -> cons(0, l) in f nil[Int]` | `Cons (Num 0) (Nil TInt)` |
| `12_lista_bool.lc` | `cons(true && false, cons(true, nil[Bool]))` | `Cons (Boolean False) (Cons (Boolean True) (Nil TBool))` |
| `13_lista_de_listas.lc` | `head(cons(cons(1, nil[Int]), nil[[Int]]))` | `Cons (Num 1) (Nil TInt)` |
| `14_cons_calculado.lc` | `cons(1 + 1, tail(cons(9, cons(3, nil[Int]))))` | `Cons (Num 2) (Cons (Num 3) (Nil TInt))` |
| `15_erro_tipo_cons.lc` | `cons(true, nil[Int])` | `Type error: Erro: cons de elemento TBool em lista de TInt` |
| `16_erro_tipo_head.lc` | `head(5)` | `Type error: Erro: head exige uma lista` |
| `17_erro_tipo_cons2.lc` | `cons(1, 2)` | `Type error: Erro: o segundo argumento de cons deve ser uma lista` |
| `18_erro_execucao.lc` | `head(nil[Int])` | `Erro de execucao: head de lista vazia` |

Extras:

| Conteúdo | Saída | O que mostra |
|---|---|---|
| `(\f : (Int -> Int) -> f 3) (\x : Int -> x + 1)` | `Num 4` | função como argumento |
| `let x = 5 in (\x : Int -> x) 7 + x` | `Num 12` | o `x` do lambda esconde o `x` do `let` |
| `1 + 2 == 3 && 2 * 2 > 3` | `Boolean True` | precedência entre as camadas |
| `1 == 2 == 3` | `Erro sintatico!` | relacionais não são associativos |

---

## 7. Limitações

- `head`/`tail` de lista vazia é erro de execução (o sistema de tipos não distingue lista vazia de não vazia).
- Não há recursão (`fix`), então não dá para escrever `length` ou `sum`. Seria o próximo passo.
- O `subst` não evita captura de variáveis (limitação herdada da versão base).
- A aplicação é *call-by-name*: o argumento é substituído sem ser avaliado antes (herdado da base).
