import java.io.BufferedReader;
import java.io.BufferedWriter;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.InvalidPathException;
import java.nio.file.Path;
import java.util.List;
import java_cup.runtime.Symbol;

import static java.nio.charset.StandardCharsets.UTF_8;

public class Main {
    private static final Path TOKENS = Path.of("resultados", "tokens.txt");
    private static final Path ERRORES = Path.of("resultados", "errores.txt");

    /** Recibe una ruta de entrada. Los errores de uso o de archivos dan código 1. */
    public static void main(String[] args) {
        if (args.length != 1) {
            System.err.println("Uso: java -cp \"programa/bin;programa/lib/*\" Main pruebas/entrada.txt");
            System.exit(1);
        }

        try {
            Path fuente = Path.of(args[0]);
            if (!Files.isRegularFile(fuente) || !Files.isReadable(fuente)) {
                throw new IOException("No se puede leer el archivo: " + fuente);
            }

            // Evita que un reporte sobrescriba el propio archivo de entrada.
            for (Path salida : List.of(TOKENS, ERRORES)) {
                if (Files.exists(salida) && Files.isSameFile(fuente, salida)) {
                    throw new IOException("La entrada coincide con un reporte: " + salida);
                }
            }

            Files.createDirectories(TOKENS.getParent());
            analizar(fuente);
        } catch (IOException | InvalidPathException e) {
            System.err.println("No se pudo completar el análisis: " + e.getMessage());
            System.exit(1);
        }
    }

    /** Lee la fuente, escribe los tokens y consulta los errores incluso si ocurren al final. */
    private static void analizar(Path fuente) throws IOException {
        int cantidad = 0;
        List<String> errores;

        try (BufferedReader entrada = Files.newBufferedReader(fuente, UTF_8);
             BufferedWriter salida = Files.newBufferedWriter(TOKENS, UTF_8)) {

            entrada.mark(1);
            if (entrada.read() != '\uFEFF') {
                entrada.reset();
            }

            Lexer lexer = new Lexer(entrada);
            salida.write("TIPO\t\tLEXEMA\t\tLINEA\t\tCOLUMNA");
            salida.newLine();

            Symbol token;
            while ((token = lexer.next_token()).sym != sym.EOF) {
                // Escritura del token con el valor y la ubicacion en el archivo fuente.
                String tipo = sym.terminalNames[token.sym];
                salida.write(tipo + "\t\t" + token.value + "\t\t" + token.left + "\t\t" + token.right);
                salida.newLine();
                cantidad++;
            }

            errores = lexer.getErrores();
        }

        Files.write(ERRORES, errores, UTF_8);
        System.out.println("Archivo fuente: " + fuente);
        System.out.println("Tokens reconocidos: " + cantidad + " -> " + TOKENS);
        System.out.println("Errores léxicos: " + errores.size() + " -> " + ERRORES);
        for (String error : errores) {
            System.err.println(error);
        }
    }
}
