import static org.objectweb.asm.Opcodes.*;
import org.objectweb.asm.tree.*;

/** K3343 only. Build-time patcher. No helper classes on the unit. */
class PatchSmooth {
    static final String INPUT = "de/vw/mib/asl/internal/system/input/";
    static final String BASE = INPUT + "AbstractInputDevice";
    static final String TOUCH = "de/vw/mib/input/devices/TouchInputDeviceListener";
    static final String RECT = "de/vw/mib/graphics/Rectangle";
    static final String FIELD = "superbListener";

    static MethodNode method(ClassNode c, String name) {
        return c.methods.stream().filter(m -> m.name.equals(name)).findFirst().orElseThrow();
    }

    // Only registration pays for finding the single listener. Keep the original
    // HashSet and its iteration order for every other case.
    static void listeners(ClassNode c) {
        c.fields.add(new FieldNode(ACC_PROTECTED | ACC_VOLATILE, FIELD, "Ljava/lang/Object;", null, null));
        for (String name : new String[]{"addInputDeviceListener", "removeInputDeviceListener"}) {
            MethodNode m = method(c, name);
            AbstractInsnNode ret = m.instructions.getLast();
            if (ret.getOpcode() != RETURN) throw new IllegalStateException(name);
            m.access |= ACC_SYNCHRONIZED;
            InsnList p = new InsnList();
            LabelNode many = new LabelNode(), assign = new LabelNode();
            p.add(new VarInsnNode(ALOAD, 0));
            p.add(new VarInsnNode(ALOAD, 0));
            p.add(new FieldInsnNode(GETFIELD, BASE, "listeners", "Ljava/util/Set;"));
            p.add(new InsnNode(DUP));
            p.add(new MethodInsnNode(INVOKEINTERFACE, "java/util/Set", "size", "()I", true));
            p.add(new InsnNode(ICONST_1));
            p.add(new JumpInsnNode(IF_ICMPNE, many));
            p.add(new MethodInsnNode(INVOKEINTERFACE, "java/util/Set", "iterator", "()Ljava/util/Iterator;", true));
            p.add(new MethodInsnNode(INVOKEINTERFACE, "java/util/Iterator", "next", "()Ljava/lang/Object;", true));
            p.add(new JumpInsnNode(GOTO, assign));
            p.add(many);
            p.add(new InsnNode(POP));
            p.add(new InsnNode(ACONST_NULL));
            p.add(assign);
            p.add(new FieldInsnNode(PUTFIELD, BASE, FIELD, "Ljava/lang/Object;"));
            m.instructions.insertBefore(ret, p);
        }
    }

    static void touch(ClassNode c) {
        MethodNode m = method(c, "updateTouchInput");
        if (!m.desc.equals("(IIIIIII)V")) throw new IllegalStateException(m.desc);
        InsnList p = new InsnList();
        LabelNode original = new LabelNode();
        p.add(new VarInsnNode(ALOAD, 0));
        p.add(new FieldInsnNode(GETFIELD, BASE, FIELD, "Ljava/lang/Object;"));
        p.add(new InsnNode(DUP));
        p.add(new JumpInsnNode(IFNULL, original));
        p.add(new TypeInsnNode(CHECKCAST, TOUCH));
        for (int i = 1; i <= 7; i++) p.add(new VarInsnNode(ILOAD, i));
        p.add(new MethodInsnNode(INVOKEINTERFACE, TOUCH, m.name, m.desc, true));
        p.add(new InsnNode(RETURN));
        p.add(original);
        p.add(new InsnNode(POP));
        m.instructions.insert(p);
    }

    // Fuse only intersection(new Rectangle(...)) in the two scissor paths.
    static void clipping(ClassNode c, MethodNode clip) {
        MethodNode m = method(c, "enableClipping");
        int count = 0;
        for (AbstractInsnNode n : m.instructions.toArray()) {
            if (!(n instanceof MethodInsnNode init) || !init.owner.equals(RECT)
                    || !init.name.equals("<init>") || !init.desc.equals("(IIII)V")) continue;
            if (!(n.getNext() instanceof MethodInsnNode call) || !call.name.equals("intersection")
                    || !call.owner.equals(RECT)) throw new IllegalStateException("intersection");
            AbstractInsnNode start = n.getPrevious();
            while (start.getOpcode() != NEW) start = start.getPrevious();
            if (!((TypeInsnNode) start).desc.equals(RECT) || start.getNext().getOpcode() != DUP)
                throw new IllegalStateException("clip bounds");
            m.instructions.remove(start.getNext());
            m.instructions.remove(start);
            m.instructions.remove(init);
            m.instructions.set(call, new MethodInsnNode(INVOKESTATIC, c.name, clip.name, clip.desc, false));
            count++;
        }
        if (count != 2) throw new IllegalStateException("scissor paths");
        c.methods.add(clip);
    }

    public static void main(String[] args) throws Exception {
        String panel = "de/vw/mib/asl/internal/system/AslTargetSystemKeyPanelHandling";
        for (String name : new String[]{panel, BASE, INPUT + "TouchInputDeviceImpl", "de/vw/mib/widgets/ui/AbstractWidgetUI"}) {
            ClassNode c = PatchWheel.read(args[0] + "/" + name + ".class");
            if (name.equals(panel)) PatchWheel.balanceGesture(c);
            else if (name.equals(BASE)) listeners(c);
            else if (name.startsWith(INPUT)) touch(c);
            else clipping(c, method(PatchWheel.read(args[1]), "superbClip"));
            PatchWheel.write(c, args[2] + "/" + name + ".class");
        }
    }
}
