{
module Parser where
import Lexer
}

%name parser
%tokentype { Token }
%error { parseError }

%token
    num     { TokNum $$ }
    var     { TokVar $$ }
    '+'     { TokSum }
    '-'     { TokSub }
    '*'     { TokMult }
    '('     { TokOpenPar }
    ')'     { TokClosePar }
    true    { TokTrue }
    false   { TokFalse }
    '&&'    { TokAnd }
    '||'    { TokOr }
    not     { TokNot }
    '=='    { TokEq }
    '>'     { TokGt }
    '<'     { TokLt }
    if      { TokIf }
    then    { TokThen }
    else    { TokElse }
    '\\'    { TokLam }
    ':'     { TokColon }
    '->'    { TokArrow }
    let     { TokLet }
    in      { TokIn }
    '='     { TokAssign }
    'Int'   { TokTInt }
    'Bool'  { TokTBool }
    nil     { TokNil }
    cons    { TokCons }
    isnil   { TokIsNil }
    head    { TokHead }
    tail    { TokTail }
    '['     { TokOpenBracket }
    ']'     { TokCloseBracket }
    ','     { TokComma }

%%

Exp   : '\\' var ':' Type '->' Exp      { Lam $2 $4 $6 }
      | let var '=' Exp in Exp          { Let $2 $4 $6 }
      | if Exp then Exp else Exp        { If $2 $4 $6 }
      | OrExp                           { $1 }

OrExp : OrExp '||' AndExp               { Or $1 $3 }
      | AndExp                          { $1 }

AndExp : AndExp '&&' RelExp             { And $1 $3 }
       | RelExp                         { $1 }

RelExp : ArExp '==' ArExp               { Equal $1 $3 }
       | ArExp '>' ArExp                { Gt $1 $3 }
       | ArExp '<' ArExp                { Lt $1 $3 }
       | ArExp                          { $1 }

ArExp : ArExp '+' Term                  { Sum $1 $3 }
      | ArExp '-' Term                  { Sub $1 $3 }
      | Term                            { $1 }

Term  : Term '*' Unary                  { Mult $1 $3 }
      | Unary                           { $1 }

Unary : not Unary                       { Not $2 }
      | AppExp                          { $1 }

AppExp : AppExp Atom                    { App $1 $2 }
       | Atom                           { $1 }

Atom  : num                             { Num $1 }
      | true                            { Boolean True }
      | false                           { Boolean False }
      | var                             { Var $1 }
      | '(' Exp ')'                     { $2 }
      -- Listas
      | nil '[' Type ']'                { Nil $3 }
      | cons '(' Exp ',' Exp ')'        { Cons $3 $5 }
      | isnil '(' Exp ')'               { IsNil $3 }
      | head '(' Exp ')'                { Head $3 }
      | tail '(' Exp ')'                { Tail $3 }

Type  : 'Int'                           { TInt }
      | 'Bool'                          { TBool }
      | '(' Type '->' Type ')'          { TFun $2 $4 }
      | '[' Type ']'                    { TList $2 }

{
parseError :: [Token] -> a
parseError ts = error ("Erro sintatico! Tokens restantes: " ++ show (take 5 ts))
}
