# Interpretador do Lambda Cálculo com Listas

Felipe Soldatelli Motta e Nicole Moritz Schneider

Trabalho final de Linguagens de Programação (UFFS, 2026-2). Partimos do interpretador do lambda cálculo tipado feito em aula, completamos o que faltava da base e adicionamos listas, no estilo de Haskell e OCaml.

## Como rodar

Precisa do GHC e do Happy.

```bash
happy Parser.y
runghc Main.hs < exemplos/09_let_lista.lc
```

Para rodar todos os exemplos:

```bash
./rodar_exemplos.sh
```

Para ver a avaliação passo a passo:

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

## A linguagem

Base:

| | Sintaxe | Exemplo |
|---|---|---|
| Aritmética | `+` `-` `*` | `2 * 3 + 1` |
| Booleanos | `true` `false` `&&` `\|\|` `not` | `not true \|\| false` |
| Relacionais | `==` `>` `<` | `3 > 2` |
| Condicional | `if c then a else b` | `if 3 > 2 then 1 else 0` |
| Lambda | `\x : T -> e` | `\x : Int -> x + 1` |
| Aplicação | `f x` | `(\x : Int -> x + 1) 41` |
| Let | `let x = e1 in e2` | `let x = 5 in x * 2` |
| Tipos | `Int`, `Bool`, `(T1 -> T2)`, `[T]` | `\f : (Int -> Int) -> f 3` |

O tipo função precisa estar entre parênteses, porque a seta também separa o parâmetro do corpo do lambda.

Listas:

| | Sintaxe | Equivalente em Haskell |
|---|---|---|
| Tipo | `[T]` | `[T]` |
| Lista vazia | `nil[T]` | `[]` |
| Adiciona na frente | `cons(x, l)` | `x : l` |
| Testa se é vazia | `isnil(l)` | `null l` |
| Primeiro elemento | `head(l)` | `head l` |
| Resto | `tail(l)` | `tail l` |

## Por que listas

Lista é a estrutura de dados mais usada em linguagem funcional, e implementar ela mexe em tudo: tokens, gramática, AST, tipos e avaliação. Além disso, `[T]` é um tipo que depende de outro tipo, coisa que a linguagem ainda não tinha, então o verificador de tipos também precisou mudar.

Duas escolhas que fizemos:

- `nil` leva o tipo junto (`nil[Int]`). A linguagem não infere tipos, então sem isso não teria como saber de que tipo é uma lista vazia. É o mesmo jeito que o livro do Pierce (Types and Programming Languages, seção 11.12) resolve.
- `cons` é escrito como função, `cons(a, b)`, e não como operador (`a :: b`). Assim toda construção de lista começa com uma palavra reservada e termina fechando parêntese ou colchete, e não briga com a aplicação de função `f x` na gramática. O Happy gera o parser sem nenhum conflito.

## O que mudou em cada arquivo

**Completando a base.** A versão de aula só rodava `+`, `*` e parênteses; a AST já tinha lambda e `if`, mas o lexer e o parser não.

- `Lexer.hs`: tokens para o resto dos operadores, palavras reservadas, variáveis e tipos. Os símbolos de dois caracteres (`->`, `==`, `&&`, `||`) são testados antes dos de um, e as palavras reservadas antes do caso de variável. A AST ganhou `Sub`, `And`, `Or`, `Not`, `Gt`, `Lt` e `Let`.
- `Parser.y`: gramática separada em níveis de precedência, do mais fraco para o mais forte: lambda/let/if, `||`, `&&`, relacionais, `+ -`, `*`, `not`, aplicação, átomos. Os relacionais não são associativos (`1 == 2 == 3` dá erro de sintaxe).
- `TypeChecker.hs`: os casos que faltavam, incluindo `Mult` e `Let`. A função `binOp` evita repetir o mesmo código para cada operador binário.
- `Interpreter.hs`: `step` e `subst` para os novos construtores. `&&` e `||` só avaliam o lado direito quando precisam. O `eval` antigo só devolvia `Int`; agora ele aplica `step` até a expressão parar de mudar e devolve o que sobrou.

**Listas.**

- `Lexer.hs`: tokens `nil`, `cons`, `isnil`, `head`, `tail`, `[`, `]` e `,`. Na AST, `TList` em `Ty` e `Nil`, `Cons`, `IsNil`, `Head` e `Tail` em `Expr`.
- `Parser.y`: as construções de lista ficam no nível dos átomos, então podem ser usadas como argumento de função ou operando sem parênteses extras. O tipo `[T]` entrou na regra `Type`.
- `TypeChecker.hs`: regras abaixo.
- `Interpreter.hs`: regras abaixo.

## Tipos

```
                         Γ ⊢ e1 : T    Γ ⊢ e2 : [T]            Γ ⊢ e : [T]
──────────────── T-Nil   ──────────────────────────── T-Cons   ─────────────────── T-IsNil
Γ ⊢ nil[T] : [T]           Γ ⊢ cons(e1, e2) : [T]              Γ ⊢ isnil(e) : Bool

   Γ ⊢ e : [T]                   Γ ⊢ e : [T]
──────────────── T-Head      ───────────────────── T-Tail
Γ ⊢ head(e) : T              Γ ⊢ tail(e) : [T]
```

Todos os elementos de uma lista têm o mesmo tipo, como em Haskell. `cons(true, nil[Int])`, `head(5)` e `cons(1, 2)` são recusados antes de rodar. Já `head(nil[Int])` passa na verificação (o tipo é `Int`) e só dá erro na execução, igual ao `head []` do Haskell.

## Avaliação

Uma lista já está avaliada quando é `nil[T]` ou um `cons` de dois valores.

```
isnil(nil[T])        → true
isnil(cons(v1, v2))  → false
head(cons(v1, v2))   → v1
tail(cons(v1, v2))   → v2
e1 → e1'  ⟹  cons(e1, e2) → cons(e1', e2)
e2 → e2'  ⟹  cons(v1, e2) → cons(v1, e2')
```

Em `isnil`, `head` e `tail`, se o argumento ainda não é valor, ele é avaliado primeiro.

## Exemplos

Ficam na pasta `exemplos/`.

| Arquivo | Programa | Resultado |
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

Os quatro últimos são de propósito: três erros de tipo e um erro de execução.

## Limitações

- `head` e `tail` de lista vazia só são pegos na execução.
- Não tem recursão (`fix`), então ainda não dá para escrever `length` ou `sum`. Seria o próximo passo.
- A substituição não renomeia variáveis para evitar captura. Isso já era assim na versão de aula.
- A aplicação é call-by-name: o argumento entra no corpo da função sem ser avaliado antes. Também veio da versão de aula.
