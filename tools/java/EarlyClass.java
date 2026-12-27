/** Use the same class version and verifier as the key helper. */
class EarlyClass {
    public static void main(String[] args) throws Exception {
        PatchWheel.write(PatchWheel.read(args[0]), args[1]);
    }
}
