module Lexer where

import Data.Char (isDigit, isSpace, isAlpha, isAlphaNum)

type Id = String

data Token = TokNum Int
           | TokSum
           | TokSub
           | TokMult
           | TokOpenPar
           | TokClosePar
           | TokTrue
           | TokFalse
           | TokAnd
           | TokOr
           | TokNot
           | TokEq
           | TokGt
           | TokLt
           | TokIf
           | TokThen
           | TokElse
           | TokVar Id
           | TokLam
           | TokColon
           | TokArrow
           | TokLet
           | TokIn
           | TokAssign
           | TokTInt
           | TokTBool
           -- Listas
           | TokNil
           | TokCons
           | TokIsNil
           | TokHead
           | TokTail
           | TokOpenBracket
           | TokCloseBracket
           | TokComma
           deriving (Show, Eq)

data Expr = Num Int
          | Boolean Bool
          | Sum Expr Expr
          | Sub Expr Expr
          | Mult Expr Expr
          | And Expr Expr
          | Or Expr Expr
          | Not Expr
          | Equal Expr Expr
          | Gt Expr Expr
          | Lt Expr Expr
          | If Expr Expr Expr
          | Var Id
          | Lam Id Ty Expr
          | App Expr Expr
          | Let Id Expr Expr
          -- Listas
          | Nil Ty            -- nil[T]
          | Cons Expr Expr    -- cons(e1, e2)
          | IsNil Expr        -- isnil(e)
          | Head Expr         -- head(e)
          | Tail Expr         -- tail(e)
          deriving (Show, Eq)

data Ty = TInt
        | TBool
        | TFun Ty Ty
        | TList Ty          -- [T]
        deriving (Show, Eq)

lexer :: String -> [Token]
lexer [] = []
-- Símbolos de dois caracteres vêm antes dos de um
lexer ('-':'>':cs) = TokArrow : lexer cs
lexer ('=':'=':cs) = TokEq : lexer cs
lexer ('&':'&':cs) = TokAnd : lexer cs
lexer ('|':'|':cs) = TokOr : lexer cs
lexer ('+':cs) = TokSum : lexer cs
lexer ('-':cs) = TokSub : lexer cs
lexer ('*':cs) = TokMult : lexer cs
lexer ('(':cs) = TokOpenPar : lexer cs
lexer (')':cs) = TokClosePar : lexer cs
lexer ('>':cs) = TokGt : lexer cs
lexer ('<':cs) = TokLt : lexer cs
lexer ('=':cs) = TokAssign : lexer cs
lexer ('\\':cs) = TokLam : lexer cs
lexer (':':cs) = TokColon : lexer cs
lexer ('[':cs) = TokOpenBracket : lexer cs
lexer (']':cs) = TokCloseBracket : lexer cs
lexer (',':cs) = TokComma : lexer cs
lexer (c:cs) | isSpace c = lexer cs
             | isDigit c = lexNum (c:cs)
             | isAlpha c = lexKw (c:cs)
             | otherwise = error ("Erro lexico: caracter invalido '" ++ [c] ++ "'")

lexNum :: String -> [Token]
lexNum cs = case span isDigit cs of
              (numStr, rest) -> TokNum (read numStr) : lexer rest

-- Palavras reservadas e variáveis. O caso (var, rest) fica sempre por último.
lexKw :: String -> [Token]
lexKw cs = case span isAlphaNum cs of
             ("true", rest)  -> TokTrue : lexer rest
             ("false", rest) -> TokFalse : lexer rest
             ("not", rest)   -> TokNot : lexer rest
             ("if", rest)    -> TokIf : lexer rest
             ("then", rest)  -> TokThen : lexer rest
             ("else", rest)  -> TokElse : lexer rest
             ("let", rest)   -> TokLet : lexer rest
             ("in", rest)    -> TokIn : lexer rest
             ("Int", rest)   -> TokTInt : lexer rest
             ("Bool", rest)  -> TokTBool : lexer rest
             ("nil", rest)   -> TokNil : lexer rest
             ("cons", rest)  -> TokCons : lexer rest
             ("isnil", rest) -> TokIsNil : lexer rest
             ("head", rest)  -> TokHead : lexer rest
             ("tail", rest)  -> TokTail : lexer rest
             (var, rest)     -> TokVar var : lexer rest
