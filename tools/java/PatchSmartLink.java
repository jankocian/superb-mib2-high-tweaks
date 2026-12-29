import org.objectweb.asm.Opcodes;
import org.objectweb.asm.tree.*;

class PatchSmartLink {
    public static void main(String[] args) throws Exception {
        ClassNode c = PatchWheel.read(args[0]);
        for (MethodNode m : c.methods) {
            if (!m.name.equals("performStateEntryAction") || !m.desc.equals("(IZ)V")) continue;
            boolean main = false;
            MethodInsnNode show = null;
            for (AbstractInsnNode op : m.instructions) {
                if (op instanceof LdcInsnNode) main = "Sm_B005".equals(((LdcInsnNode) op).cst);
                if (main && op instanceof MethodInsnNode && ((MethodInsnNode) op).name.equals("createAndSubmitShowView")) {
                    if (show != null) throw new IllegalStateException("duplicate SmartLink view");
                    show = (MethodInsnNode) op;
                    main = false;
                }
            }
            if (show == null) break;
            MethodInsnNode call = new MethodInsnNode(Opcodes.INVOKESTATIC, "com/wlcp/hmi/WlRuntime", "userOpen", "()V", false);
            m.instructions.insert(show, call);
            Guard.wrapCall(c.name, m, call, new InsnList());
            Guard.checkAllGuarded(c, "com/wlcp/hmi/");
            PatchWheel.write(c, args[1]);
            verifyEntry(PatchWheel.read(args[1]));
            return;
        }
        throw new IllegalStateException("missing SmartLink view");
    }

    // Check the emitted K3343 switch target independently of the view-name search.
    static void verifyEntry(ClassNode c) {
        int calls = 0;
        boolean main = false;
        for (MethodNode m : c.methods) {
            if (!m.name.equals("performStateEntryAction")) continue;
            for (AbstractInsnNode op : m.instructions) {
                if (op instanceof MethodInsnNode && ((MethodInsnNode) op).name.equals("userOpen")) calls++;
                if (!(op instanceof LookupSwitchInsnNode)) continue;
                LookupSwitchInsnNode table = (LookupSwitchInsnNode) op;
                int index = table.keys.indexOf(27);
                if (index < 0) continue;
                String path = "";
                for (AbstractInsnNode n = table.labels.get(index); n != null && n.getOpcode() != Opcodes.GOTO; n = n.getNext()) {
                    if (n instanceof LdcInsnNode) path += ((LdcInsnNode) n).cst;
                    if (n instanceof MethodInsnNode) path += "/" + ((MethodInsnNode) n).name;
                }
                main = path.equals("Sm_B005/getIncludeDdpGroupId/createAndSubmitShowView/userOpen");
            }
        }
        if (!main || calls != 1) throw new IllegalStateException("unexpected SmartLink entry path");
    }
}
