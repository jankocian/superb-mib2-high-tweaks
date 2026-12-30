import de.vw.mib.graphics.Rectangle;

class SmoothClip {
    // Match K3343's per-axis empty intersection and overflow rules.
    private static Rectangle superbClip(Rectangle base, int x, int y, int width, int height) {
        int left = Math.max(base.x, x);
        int top = Math.max(base.y, y);
        long right = Math.min((long) base.x + base.width, (long) x + width);
        long bottom = Math.min((long) base.y + base.height, (long) y + height);
        return new Rectangle(left > right ? 0 : left, top > bottom ? 0 : top,
                (int) Math.max(0L, right - left), (int) Math.max(0L, bottom - top));
    }
}
