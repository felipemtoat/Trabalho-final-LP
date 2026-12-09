module Interpreter where

import Lexer
import Parser

-- Diz quando uma expressão já terminou de ser avaliada
isValue :: Expr -> Bool
isValue (Num _)      = True
isValue (Boolean _)  = True
isValue (Lam _ _ _)  = True
isValue (Nil _)      = True
isValue (Cons e1 e2) = isValue e1 && isValue e2
isValue _            = False

subst :: Expr -> Id -> Expr -> Expr
subst (Var y) x v
  | x == y    = v
  | otherwise = Var y
subst (App e1 e2) x v = App (subst e1 x v) (subst e2 x v)
subst (Lam y t body) x v
  | x == y = Lam y t body
  | otherwise = Lam y t (subst body x v)
subst (Sum e1 e2) x v = Sum (subst e1 x v) (subst e2 x v)
subst (Mult e1 e2) x v = Mult (subst e1 x v) (subst e2 x v)
subst (Equal e1 e2) x v = Equal (subst e1 x v) (subst e2 x v)
subst (If e1 e2 e3) x v = If (subst e1 x v) (subst e2 x v) (subst e3 x v)
subst (Sub e1 e2) x v = Sub (subst e1 x v) (subst e2 x v)
subst (And e1 e2) x v = And (subst e1 x v) (subst e2 x v)
subst (Or e1 e2) x v = Or (subst e1 x v) (subst e2 x v)
subst (Not e) x v = Not (subst e x v)
subst (Gt e1 e2) x v = Gt (subst e1 x v) (subst e2 x v)
subst (Lt e1 e2) x v = Lt (subst e1 x v) (subst e2 x v)
subst (Let y e1 e2) x v
  | x == y    = Let y (subst e1 x v) e2
  | otherwise = Let y (subst e1 x v) (subst e2 x v)
subst (Cons e1 e2) x v = Cons (subst e1 x v) (subst e2 x v)
subst (IsNil e) x v = IsNil (subst e x v)
subst (Head e) x v = Head (subst e x v)
subst (Tail e) x v = Tail (subst e x v)
subst e _ _ = e

-- Semântica small-step: cada chamada dá um passo
step :: Expr -> Expr
step (Sum (Num n1) (Num n2)) = Num (n1 + n2)
step (Sum (Num n1) e2) =
    let e2' = step e2
     in Sum (Num n1) e2'
step (Sum e1 e2) =
    let e1' = step e1
     in Sum e1' e2
step (Mult (Num n1) (Num n2)) = Num (n1 * n2)
step (Mult (Num n1) e2) =
    let e2' = step e2
     in Mult (Num n1) e2'
step (Mult e1 e2) =
    let e1' = step e1
     in Mult e1' e2
step (Sub (Num n1) (Num n2)) = Num (n1 - n2)
step (Sub (Num n1) e2) = Sub (Num n1) (step e2)
step (Sub e1 e2) = Sub (step e1) e2
-- && e || com curto-circuito
step (And (Boolean True) e2) = e2
step (And (Boolean False) _) = Boolean False
step (And e1 e2) = And (step e1) e2
step (Or (Boolean True) _) = Boolean True
step (Or (Boolean False) e2) = e2
step (Or e1 e2) = Or (step e1) e2
step (Not (Boolean b)) = Boolean (not b)
step (Not e) = Not (step e)
step (Equal (Num n1) (Num n2)) = Boolean (n1 == n2)
step (Equal (Num n1) e2) = Equal (Num n1) (step e2)
step (Equal e1 e2) = Equal (step e1) e2
step (Gt (Num n1) (Num n2)) = Boolean (n1 > n2)
step (Gt (Num n1) e2) = Gt (Num n1) (step e2)
step (Gt e1 e2) = Gt (step e1) e2
step (Lt (Num n1) (Num n2)) = Boolean (n1 < n2)
step (Lt (Num n1) e2) = Lt (Num n1) (step e2)
step (Lt e1 e2) = Lt (step e1) e2
step (If (Boolean True) e2 _) = e2
step (If (Boolean False) _ e3) = e3
step (If e1 e2 e3) = If (step e1) e2 e3
step (App (Lam x t body) arg) = subst body x arg
step (App e1 e2) = App (step e1) e2
step (Let x e1 e2) = subst e2 x e1
-- E-Cons1 / E-Cons2: avalia a cabeça, depois a cauda
-- (sem otherwise: se os dois lados já são valores, cai em step e = e)
step (Cons e1 e2)
  | not (isValue e1) = Cons (step e1) e2
  | not (isValue e2) = Cons e1 (step e2)
-- E-IsNilNil / E-IsNilCons / E-IsNil
step (IsNil e)
  | isValue e = case e of
                  Nil _    -> Boolean True
                  _        -> Boolean False
  | otherwise = IsNil (step e)
-- E-HeadCons / E-Head
step (Head e)
  | isValue e = case e of
                  Cons v _ -> v
                  _        -> error "Erro de execucao: head de lista vazia"
  | otherwise = Head (step e)
-- E-TailCons / E-Tail
step (Tail e)
  | isValue e = case e of
                  Cons _ vs -> vs
                  _         -> error "Erro de execucao: tail de lista vazia"
  | otherwise = Tail (step e)
step e = e

execute :: Expr -> [Expr]
execute e | step e == e = [e]
          | otherwise   = e : execute (step e)

-- Aplica step até não mudar mais e devolve a expressão final
eval :: Expr -> Expr
eval = last . execute
