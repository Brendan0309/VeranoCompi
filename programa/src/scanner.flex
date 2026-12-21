/* scanner.flex
   Objetivo: analizador lexico del lenguaje.
   Entrada: archivo fuente de texto. Salida: objetos Symbol de CUP
   (tipo, linea, columna y lexema). */
import java_cup.runtime.*;

%%

%class Lexer
%unicode
%cup
%line
%column

%{
  /* Crea un Symbol con linea y columna en base 1 (JFlex cuenta desde 0). */
  private Symbol symbol(int type) {
    return new Symbol(type, yyline + 1, yycolumn + 1);
  }
  private Symbol symbol(int type, Object value) {
    return new Symbol(type, yyline + 1, yycolumn + 1, value);
  }

  /* Token con el lexema como valor (lo usara el archivo de salida). */
  private Symbol token(int type) {
    return symbol(type, yytext());
  }

  /* Inicio de un comentario multilinea (para el error si no se cierra). */
  private int comLinea, comCol;

  /* Lista de errores lexicos encontrados (se consulta desde Main). */
  private java.util.List<String> errores = new java.util.ArrayList<String>();
  public java.util.List<String> getErrores() { return errores; }

  /* Guarda un error en la lista (sin cambiar de estado). */
  private void registrarError(String mensaje, int linea, int col, String lexema) {
    errores.add("Error lexico en linea " + linea + ", columna " + col
        + ": " + mensaje + " -> " + lexema);
  }

  /* Modo panico: registra el error del token actual y descarta el resto
     de la linea (estado SALTAR_LINEA); el analisis sigue en la siguiente linea. */
  private void reportarError(String mensaje) {
    registrarError(mensaje, yyline + 1, yycolumn + 1, yytext());
    yybegin(SALTAR_LINEA);
  }
%}

/*Macros*/
FinLinea       = \r|\n|\r\n
Blanco         = {FinLinea} | [ \t\f]

Identificador  = [a-zA-Z_][a-zA-Z0-9_]*
Entero         = 0 | [1-9][0-9]*
Flotante       = 0\.0 | (0|[1-9][0-9]*) \. ([0-9]*[1-9] | 0)

/* Numeros mal formados (se reportan como error) */
CeroIzquierda  = 0 [0-9]+ ( \. [0-9]* )?
CeroFinal      = (0|[1-9][0-9]*) \. [0-9]* 0

Escape         = \\[nt\\'\"]
Caracter       = ' ([^'\\\r\n] | {Escape}) '
Cadena         = \" ([^\"\\\r\n] | {Escape})* \"

/* Literales mal formados (se reportan como error) */
CaracterMalo     = ' [^'\r\n]* '
CadenaSinCerrar  = \" ([^\"\\\r\n] | {Escape})*

/* Estados exclusivos */
%xstate COMENTARIO, SALTAR_LINEA

%%

/* Espacios y comentarios*/
{Blanco}              { /* ignorar */ }
"|" [^\r\n]*          { /* comentario de una linea: se descarta */ }

"\u00A1"              { comLinea = yyline + 1; comCol = yycolumn + 1;
                        yybegin(COMENTARIO); }
<COMENTARIO> {
  "!"                 { yybegin(YYINITIAL); }
  [^!]+               { /* contenido del comentario: se descarta */ }
}

/*Palabras reservadas*/
"glob"      { return token(sym.GLOB); }
"loc"       { return token(sym.LOC); }
"gift"      { return token(sym.GIFT); }
"navidad"   { return token(sym.NAVIDAD); }
"coal"      { return token(sym.COAL); }
"if"        { return token(sym.IF); }
"elif"      { return token(sym.ELIF); }
"else"      { return token(sym.ELSE); }
"switch"    { return token(sym.SWITCH); }
"case"      { return token(sym.CASE); }
"default"   { return token(sym.DEFAULT); }
"loop"      { return token(sym.LOOP); }
"exit"      { return token(sym.EXIT); }
"when"      { return token(sym.WHEN); }
"end"       { return token(sym.END); }
"return"    { return token(sym.RETURN); }
"break"     { return token(sym.BREAK); }
"show"      { return token(sym.SHOW); }
"get"       { return token(sym.GET); }
"pot"       { return token(sym.POT); }
"mod"       { return token(sym.MOD); }

/* Tipos y booleanos */
"int"       { return token(sym.TIPO_INT); }
"float"     { return token(sym.TIPO_FLOAT); }
"bool"      { return token(sym.TIPO_BOOL); }
"char"      { return token(sym.TIPO_CHAR); }
"string"    { return token(sym.TIPO_STRING); }
"true" | "false"  { return token(sym.LIT_BOOL); }

/* Identificador (despues de las reservadas) */
{Identificador}   { return token(sym.ID); }

/* Numeros: primero los validos, luego los errores */
{Flotante}        { return token(sym.LIT_FLOAT); }
{Entero}          { return token(sym.LIT_INT); }
{CeroIzquierda}   { reportarError("Numero con ceros a la izquierda"); }
{CeroFinal}       { reportarError("Flotante con ceros al final"); }

/*Char y string*/
{Caracter}        { return token(sym.LIT_CHAR); }
{CaracterMalo}    { reportarError("Literal char mal formado"); }
{Cadena}          { return token(sym.LIT_STRING); }
{CadenaSinCerrar} { reportarError("String sin cerrar"); }

/*   Simbolos del lenguaje*/
"\u00BF"    { return token(sym.ABRE_BLOQUE); }
"?"         { return token(sym.CIERRA_BLOQUE); }
"\u0283"    { return token(sym.ABRE_INDICE); }
"\u0285"    { return token(sym.CIERRA_INDICE); }
"\u0454"    { return token(sym.ABRE_PAR); }
"\u044D"    { return token(sym.CIERRA_PAR); }
","         { return token(sym.COMA); }
"\u0370"    { return token(sym.ASIGNA); }
"\u00BB"    { return token(sym.FIN_SENT); }

/*Operadores */
"+"   { return token(sym.SUMA); }
"-"   { return token(sym.RESTA); }
"*"   { return token(sym.MULT); }
"/"   { return token(sym.DIV); }
"//"  { return token(sym.DIV_ENT); }
"++"  { return token(sym.INCR); }
"--"  { return token(sym.DECR); }
"<"   { return token(sym.MENOR); }
"<="  { return token(sym.MENOR_IGUAL); }
">"   { return token(sym.MAYOR); }
">="  { return token(sym.MAYOR_IGUAL); }
"="   { return token(sym.IGUAL); }
"!="  { return token(sym.DIFERENTE); }
"\u03BB"  { return token(sym.AND); }
"\u03B8"  { return token(sym.OR); }
"\u03A3"  { return token(sym.NOT); }

/*Modo panico: descartar el resto de la linea con error*/
<SALTAR_LINEA> {
  [^\r\n]+            { /* descartar */ }
  {FinLinea}          { yybegin(YYINITIAL); }
}

/*Fin de archivo*/
<COMENTARIO> <<EOF>>  { yybegin(YYINITIAL);
                        registrarError("Comentario multilinea sin cerrar",
                                       comLinea, comCol, "\u00A1...");
                        return symbol(sym.EOF); }
<YYINITIAL, SALTAR_LINEA> <<EOF>>  { return symbol(sym.EOF); }

/* Cualquier otro caracter*/
[^]         { reportarError("Caracter no reconocido"); }