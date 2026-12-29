import org.objectweb.asm.tree.*;

/** javac 8 compiles string concatenation to StringBuilder. K3343 has StringBuffer. */
class RouteClass {
    static String legacy(String s) {
        return s.replace("java/lang/StringBuilder", "java/lang/StringBuffer");
    }
    public static void main(String[] args) throws Exception {
        ClassNode c = PatchWheel.read(args[0]);
        for (MethodNode m : c.methods) for (AbstractInsnNode op : m.instructions) {
            if (op instanceof TypeInsnNode) {
                TypeInsnNode t = (TypeInsnNode) op;
                t.desc = legacy(t.desc);
            } else if (op instanceof MethodInsnNode) {
                MethodInsnNode call = (MethodInsnNode) op;
                call.owner = legacy(call.owner);
                call.desc = legacy(call.desc);
            }
        }
        PatchWheel.write(c, args[1]);
    }
}
