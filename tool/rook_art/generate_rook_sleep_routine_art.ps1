Add-Type -AssemblyName System.Drawing
$drawingAssembly = [System.Drawing.Bitmap].Assembly.Location
$drawingPrimitivesAssembly = [System.Drawing.Color].Assembly.Location
$gdiAssembly = Join-Path (Split-Path $drawingAssembly) 'System.Private.Windows.GdiPlus.dll'
$windowsCoreAssembly = Join-Path (Split-Path $drawingAssembly) 'System.Private.Windows.Core.dll'

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$readyPath = Join-Path $repoRoot 'assets/rook/rook-ready-transparent.png'
$mainPngPath = Join-Path $repoRoot 'assets/rook/rook-sleep-routine-transparent.png'
$bubblePngPath = Join-Path $repoRoot 'assets/rook/rook-sleep-routine-bubble-overlay.png'
$svgPath = Join-Path $repoRoot 'assets/rook/rook-sleep-routine.svg'

Add-Type -ReferencedAssemblies @($drawingAssembly, $drawingPrimitivesAssembly, $gdiAssembly, $windowsCoreAssembly) -TypeDefinition @'
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

public static class SleepRoutineRookArt {
    private static readonly Color Ink = Color.FromArgb(255, 17, 17, 17);
    private static readonly Color Skin = Color.FromArgb(255, 245, 161, 157);
    private static readonly Color SkinEdge = Color.FromArgb(255, 244, 160, 156);
    private static readonly Color BubbleFill = Color.FromArgb(255, 224, 243, 249);

    public static void Build(string readyPath, string mainPath, string bubblePath) {
        using (var ready = new Bitmap(readyPath))
        using (var main = new Bitmap(ready.Width, ready.Height, PixelFormat.Format32bppArgb))
        using (var graphics = Graphics.FromImage(main)) {
            Configure(graphics);
            graphics.Clear(Color.Transparent);
            graphics.DrawImage(ready, 0, 0, ready.Width, ready.Height);

            FillSkinPatch(graphics, 278, 405, 330, 330);
            FillSkinPatch(graphics, 592, 405, 330, 330);
            // Cover Ready's mouth before drawing the sleeping expression.
            FillSkinPatch(graphics, 465, 680, 325, 210);

            DrawClosedEyes(graphics);
            DrawBubble(graphics, 1.0f);
            DrawSleepySmile(graphics);
            ClearOuterFourPixels(main);
            main.Save(mainPath, ImageFormat.Png);
        }

        using (var bubble = new Bitmap(1254, 1254, PixelFormat.Format32bppArgb))
        using (var graphics = Graphics.FromImage(bubble)) {
            Configure(graphics);
            graphics.Clear(Color.Transparent);
            DrawBubble(graphics, 1.2f);
            bubble.Save(bubblePath, ImageFormat.Png);
        }
    }

    private static void Configure(Graphics graphics) {
        graphics.SmoothingMode = SmoothingMode.AntiAlias;
        graphics.PixelOffsetMode = PixelOffsetMode.HighQuality;
        graphics.CompositingQuality = CompositingQuality.HighQuality;
    }

    private static void ClearOuterFourPixels(Bitmap bitmap) {
        for (var y = 0; y < bitmap.Height; y++) {
            for (var x = 0; x < bitmap.Width; x++) {
                if (x < 4 || y < 4 || x >= bitmap.Width - 4 || y >= bitmap.Height - 4) {
                    bitmap.SetPixel(x, y, Color.Transparent);
                }
            }
        }
    }

    private static void FillSkinPatch(Graphics graphics, float x, float y, float width, float height) {
        using (var path = new GraphicsPath()) {
            path.AddEllipse(x, y, width, height);
            using (var fill = new PathGradientBrush(path)) {
                fill.CenterColor = Skin;
                fill.SurroundColors = new[] { SkinEdge };
                graphics.FillPath(fill, path);
            }
        }
    }

    private static void DrawClosedEyes(Graphics graphics) {
        using (var pen = new Pen(Ink, 17f)) {
            pen.StartCap = LineCap.Round;
            pen.EndCap = LineCap.Round;
            graphics.DrawBezier(pen, 353, 548, 386, 603, 500, 603, 533, 548);
            graphics.DrawBezier(pen, 667, 548, 700, 603, 814, 603, 847, 548);
        }
    }

    private static GraphicsPath BubblePath(float scale) {
        const float cx = 716f;
        const float cy = 740f;
        var path = new GraphicsPath();
        // Compact, softly inflated bubble with a short taper toward Rook's nose.
        path.AddBezier(636, 746, 653, 739, 665, 723, 667, 706);
        path.AddBezier(667, 706, 668, 685, 691, 679, 717, 681);
        path.AddBezier(717, 681, 750, 683, 779, 701, 790, 726);
        path.AddBezier(790, 726, 802, 751, 787, 780, 761, 792);
        path.AddBezier(761, 792, 733, 803, 695, 789, 675, 771);
        path.AddBezier(675, 771, 657, 764, 645, 754, 636, 746);
        path.CloseFigure();
        using (var matrix = new Matrix()) {
            matrix.Translate(-cx, -cy, MatrixOrder.Append);
            matrix.Scale(scale, scale, MatrixOrder.Append);
            matrix.Translate(cx, cy, MatrixOrder.Append);
            path.Transform(matrix);
        }
        return path;
    }

    private static void DrawBubble(Graphics graphics, float scale) {
        const float cx = 716f;
        const float cy = 740f;
        using (var path = BubblePath(scale))
        using (var fill = new SolidBrush(BubbleFill))
        using (var outline = new Pen(Ink, 10f))
        using (var shine = new SolidBrush(Color.White)) {
            outline.LineJoin = LineJoin.Round;
            graphics.FillPath(fill, path);
            graphics.DrawPath(outline, path);
            var shineX = cx + (754f - cx) * scale - 13f * scale;
            var shineY = cy + (708f - cy) * scale - 9f * scale;
            graphics.FillEllipse(shine, shineX, shineY, 26f * scale, 18f * scale);
        }
    }

    private static void DrawSleepySmile(Graphics graphics) {
        using (var pen = new Pen(Ink, 15f)) {
            pen.StartCap = LineCap.Round;
            pen.EndCap = LineCap.Round;
            graphics.DrawBezier(pen, 542, 783, 565, 821, 626, 821, 650, 783);
        }
    }
}
'@

[SleepRoutineRookArt]::Build($readyPath, $mainPngPath, $bubblePngPath)

$encodedArt = [Convert]::ToBase64String([IO.File]::ReadAllBytes($mainPngPath))
$svg = @"
<svg xmlns="http://www.w3.org/2000/svg" width="1254" height="1254" viewBox="0 0 1254 1254" role="img" aria-label="Sleeping Rook with closed eyes, a small smile, and a snoring bubble">
  <image x="0" y="0" width="1254" height="1254" href="data:image/png;base64,$encodedArt"/>
</svg>
"@
[IO.File]::WriteAllText($svgPath, $svg, [Text.UTF8Encoding]::new($false))

Write-Output "Wrote $mainPngPath"
Write-Output "Wrote $bubblePngPath"
Write-Output "Wrote $svgPath"
