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
        balanceGesture(c);
        voice(c);
        Guard.checkAllGuarded(c, "com/superb/");
        write(c, a[1]);
        write(read(a[2]), a[3]);
        if (a.length == 6) climate(a[4], a[5]);
    }

    // K3343 BundleInfo records every lookup, even when it returns null.
    // Balance just the InputManager presence check. Keep its result on the stack.
    static void balanceGesture(ClassNode c) {
        for (MethodNode m : c.methods) {
            if (!m.name.equals("updateGesture2") || !m.desc.equals("(IIIZIIIIII)V")) continue;
            for (AbstractInsnNode n : m.instructions) {
                if (!(n instanceof MethodInsnNode call) || !call.name.equals("getService")
                        || !call.owner.equals("org/osgi/framework/BundleContext")) continue;
                if (!(n.getPrevious() instanceof VarInsnNode ref) || ref.getOpcode() != Opcodes.ALOAD
                        || !(ref.getPrevious() instanceof VarInsnNode ctx) || ctx.getOpcode() != Opcodes.ALOAD)
                    throw new IllegalStateException("gesture lookup");
                InsnList release = new InsnList();
                release.add(new VarInsnNode(Opcodes.ALOAD, ctx.var));
                release.add(new VarInsnNode(Opcodes.ALOAD, ref.var));
                release.add(new MethodInsnNode(Opcodes.INVOKEINTERFACE, call.owner, "ungetService",
                        "(Lorg/osgi/framework/ServiceReference;)Z", true));
                release.add(new InsnNode(Opcodes.POP));
                m.instructions.insert(call, release);
                return;
            }
        }
        throw new IllegalStateException("missing gesture lookup");
    }

    static void voice(ClassNode c) throws Exception {
        for (MethodNode m : c.methods) {
            if (!m.name.equals("submitHardkeyFilteredWithTouchInteractionCheck") || !m.desc.equals("(III)V")) continue;
            for (AbstractInsnNode n : m.instructions) {
                if (!(n instanceof FieldInsnNode) || !((FieldInsnNode) n).name.equals("keyLockService")) continue;
                FieldInsnNode field = (FieldInsnNode) n;
                AbstractInsnNode load = field.getPrevious();
                if (load.getOpcode() != Opcodes.ALOAD || ((VarInsnNode) load).var != 0) break;
                InsnList p = new InsnList();
                p.add(new VarInsnNode(Opcodes.ALOAD, 0));
                p.add(new FieldInsnNode(Opcodes.GETFIELD, c.name, field.name, field.desc));
                for (int i = 1; i <= 3; i++) p.add(new VarInsnNode(Opcodes.ILOAD, i));
                MethodInsnNode call = new MethodInsnNode(Opcodes.INVOKESTATIC, "com/superb/Wheel", "voice", "(" + field.desc + "III)Z", false);
                p.add(call);
                LabelNode original = new LabelNode();
                p.add(new JumpInsnNode(Opcodes.IFEQ, original));
                p.add(new InsnNode(Opcodes.RETURN));
                p.add(original);
                m.instructions.insertBefore(load, p);
                Guard.wrapCall(c.name, m, call, Guard.popArgsReturnZero(call.desc));
                return;
            }
        }
        throw new IllegalStateException("K3343 key lock missing");
    }

    // Only the heating variant includes this class. Use the same gated popup as
    // the left seat key after the stock callback has published property 299.
    static void climate(String in, String out) throws Exception {
        ClassNode c = read(in);
        String heater = "org/dsi/ifc/caraircondition/AirconSteeringWheelHeater";
        for (MethodNode m : c.methods) {
            if (!m.name.equals("dsiCarAirConditionUpdateAirconSteeringWheelHeater")
                    || !m.desc.equals("(L" + heater + ";I)V")) continue;
            AbstractInsnNode end = m.instructions.getLast();
            while (end.getOpcode() < 0) end = end.getPrevious();
            if (end.getOpcode() != Opcodes.RETURN) throw new IllegalStateException("climate return");
            InsnList p = new InsnList();
            LabelNode done = new LabelNode();
            p.add(new VarInsnNode(Opcodes.ALOAD, 1));
            p.add(new FieldInsnNode(Opcodes.GETFIELD, heater, "heating", "Z"));
            p.add(new VarInsnNode(Opcodes.ILOAD, 2));
            MethodInsnNode call = new MethodInsnNode(Opcodes.INVOKESTATIC, "com/superb/Wheel", "heatFeedback", "(ZI)Z", false);
            p.add(call);
            p.add(new JumpInsnNode(Opcodes.IFEQ, done));
            p.add(new VarInsnNode(Opcodes.ALOAD, 0));
            p.add(new FieldInsnNode(Opcodes.GETFIELD, c.name, "climatePopupOn", "Z"));
            p.add(new JumpInsnNode(Opcodes.IFNE, done));
            p.add(new VarInsnNode(Opcodes.ALOAD, 0));
            p.add(new LdcInsnNode(569));
            p.add(new LdcInsnNode(111112));
            p.add(new MethodInsnNode(Opcodes.INVOKESPECIAL, c.name, "showSeatPopup", "(II)V", false));
            p.add(done);
            m.instructions.insertBefore(end, p);
            Guard.wrapCall(c.name, m, call, Guard.popArgsReturnZero(call.desc));
            Guard.checkAllGuarded(c, "com/superb/");
            write(c, out);
            return;
        }
        throw new IllegalStateException("missing K3343 heater callback");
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
