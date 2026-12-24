import java.nio.file.*;
import org.objectweb.asm.*;
import org.objectweb.asm.tree.*;

/** Start of AslTargetSystemKeyPanelHandling.updateKey2: if (Wheel.key(this, keyboard, key, state)) return; guarded.  PatchWheel IN OUT HELPER_IN HELPER_OUT */
public class PatchWheel {
    public static void main(String[] a) throws Exception {
        ClassNode c = read(a[0]);
        MethodNode m = null;
        for (MethodNode x : c.methods) if (x.name.equals("updateKey2") && x.desc.equals("(IIIII)V")) m = x;
        if (m == null || (m.access & Opcodes.ACC_STATIC) != 0) throw new IllegalStateException("updateKey2 not found");
        InsnList p = new InsnList();
        p.add(new VarInsnNode(Opcodes.ALOAD, 0));
        for (int i = 1; i <= 3; i++) p.add(new VarInsnNode(Opcodes.ILOAD, i));
        MethodInsnNode call = new MethodInsnNode(Opcodes.INVOKESTATIC, "com/superb/Wheel", "key", "(L" + c.name + ";III)Z", false);
        p.add(call);
        LabelNode go = new LabelNode();
        p.add(new JumpInsnNode(Opcodes.IFEQ, go));
        p.add(new InsnNode(Opcodes.RETURN));
        p.add(go);
        m.instructions.insert(p);
        Guard.wrapCall(c.name, m, call, Guard.popArgsReturnZero(call.desc));   // missing or broken helper = factory behaviour
        Guard.checkAllGuarded(c, "com/superb/");
        write(c, a[1]);
        write(read(a[2]), a[3]);
    }
    static ClassNode read(String f) throws Exception {
        ClassNode c = new ClassNode(); new ClassReader(Files.readAllBytes(Paths.get(f))).accept(c, ClassReader.SKIP_FRAMES); return c;
    }
    static void write(ClassNode c, String f) throws Exception {
        c.version = 46;   // the unit's J9 accepts nothing newer
        ClassWriter w = new ClassWriter(ClassWriter.COMPUTE_MAXS); c.accept(w);
        Files.createDirectories(Paths.get(f).getParent()); Files.write(Paths.get(f), w.toByteArray());
    }
}
