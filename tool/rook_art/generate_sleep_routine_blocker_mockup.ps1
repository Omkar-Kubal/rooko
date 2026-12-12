$ErrorActionPreference = 'Stop'
$drawingAssembly = [System.Drawing.Bitmap].Assembly.Location
$drawingPrimitivesAssembly = [System.Drawing.Color].Assembly.Location
$gdiAssembly = Join-Path (Split-Path $drawingAssembly) 'System.Private.Windows.GdiPlus.dll'
$windowsCoreAssembly = Join-Path (Split-Path $drawingAssembly) 'System.Private.Windows.Core.dll'
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$rookReferencePath = Join-Path $repoRoot 'assets/rook/brand-studies/sleep-routine-rook-exact-reference.png'
$rookPath = Join-Path $repoRoot 'docs/design/mockups/sleep-routine-rook-exact-transparent.png'
$regularFontPath = Join-Path $repoRoot 'assets/fonts/GoogleSans-Regular.ttf'
$mediumFontPath = Join-Path $repoRoot 'assets/fonts/GoogleSans-Medium.ttf'
$semiBoldFontPath = Join-Path $repoRoot 'assets/fonts/GoogleSans-SemiBold.ttf'
$outputDirectory = Join-Path $repoRoot 'docs/design/mockups'
$outputPath = Join-Path $outputDirectory 'sleep-routine-blocker.png'

New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null

Add-Type -ReferencedAssemblies @($drawingAssembly, $drawingPrimitivesAssembly, $gdiAssembly, $windowsCoreAssembly) -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;

public static class SleepRoutineBlockerMockup {
    private static readonly Color White = Color.FromArgb(255, 255, 255, 255);
    private static readonly Color TextSecondary = Color.FromArgb(255, 189, 189, 189);
    private static readonly Color Panel = Color.FromArgb(255, 23, 23, 23);
    private static readonly Color SecondaryButton = Color.FromArgb(255, 48, 48, 48);

    public static void Build(
        string rookPath,
        string regularFontPath,
        string mediumFontPath,
        string semiBoldFontPath,
        string outputPath
    ) {
        using (var fonts = new PrivateFontCollection()) {
            fonts.AddFontFile(regularFontPath);
            fonts.AddFontFile(mediumFontPath);
            fonts.AddFontFile(semiBoldFontPath);
            var regular = fonts.Families[0];
            var medium = fonts.Families[1];
            var semiBold = medium;

            using (var bitmap = new Bitmap(390, 844, PixelFormat.Format32bppArgb))
            using (var graphics = Graphics.FromImage(bitmap))
            using (var rook = new Bitmap(rookPath)) {
                graphics.SmoothingMode = SmoothingMode.AntiAlias;
                graphics.PixelOffsetMode = PixelOffsetMode.HighQuality;
                graphics.CompositingQuality = CompositingQuality.HighQuality;
                graphics.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
                DrawBackground(graphics);
                DrawPanel(graphics);
                DrawContent(graphics, rook, regular, medium, semiBold);
                bitmap.Save(outputPath, ImageFormat.Png);
            }
        }
    }

    public static void PrepareTransparentRook(string sourcePath, string outputPath) {
        using (var source = new Bitmap(sourcePath))
        using (var bitmap = new Bitmap(source.Width, source.Height, PixelFormat.Format32bppArgb))
        using (var graphics = Graphics.FromImage(bitmap)) {
            graphics.DrawImageUnscaled(source, 0, 0);
            var width = bitmap.Width;
            var height = bitmap.Height;
            var background = new bool[width * height];
            var queue = new int[width * height];
            var head = 0;
            var tail = 0;

            for (var x = 0; x < width; x++) {
                EnqueueIfBackground(bitmap, background, queue, ref tail, x, 0);
                EnqueueIfBackground(bitmap, background, queue, ref tail, x, height - 1);
            }
            for (var y = 1; y < height - 1; y++) {
                EnqueueIfBackground(bitmap, background, queue, ref tail, 0, y);
                EnqueueIfBackground(bitmap, background, queue, ref tail, width - 1, y);
            }

            while (head < tail) {
                var index = queue[head++];
                var x = index % width;
                var y = index / width;
                for (var dy = -1; dy <= 1; dy++) {
                    for (var dx = -1; dx <= 1; dx++) {
                        if (dx == 0 && dy == 0) continue;
                        var nextX = x + dx;
                        var nextY = y + dy;
                        if (nextX < 0 || nextY < 0 || nextX >= width || nextY >= height) continue;
                        EnqueueIfBackground(bitmap, background, queue, ref tail, nextX, nextY);
                    }
                }
            }

            for (var y = 0; y < height; y++) {
                for (var x = 0; x < width; x++) {
                    var index = y * width + x;
                    if (!background[index]) continue;
                    bitmap.SetPixel(x, y, Color.Transparent);
                }
            }

            bitmap.Save(outputPath, ImageFormat.Png);
        }
    }

    private static void EnqueueIfBackground(
        Bitmap bitmap,
        bool[] background,
        int[] queue,
        ref int tail,
        int x,
        int y
    ) {
        var index = y * bitmap.Width + x;
        if (background[index] || !IsBackgroundCandidate(bitmap.GetPixel(x, y))) return;
        background[index] = true;
        queue[tail++] = index;
    }

    private static bool IsBackgroundCandidate(Color color) {
        var minimum = Math.Min(color.R, Math.Min(color.G, color.B));
        var maximum = Math.Max(color.R, Math.Max(color.G, color.B));
        return (color.R + color.G + color.B) / 3 >= 215 && maximum - minimum <= 90;
    }

    private static void DrawBackground(Graphics graphics) {
        using (var background = new LinearGradientBrush(
            new Rectangle(0, 0, 390, 844),
            Color.FromArgb(255, 67, 67, 67),
            Color.FromArgb(255, 20, 20, 20),
            90f
        )) {
            graphics.FillRectangle(background, 0, 0, 390, 844);
        }
        using (var silhouette = new SolidBrush(Color.FromArgb(105, 160, 160, 160)))
        using (var silhouetteShadow = new SolidBrush(Color.FromArgb(70, 110, 110, 110))) {
            graphics.FillEllipse(silhouette, 235, 122, 150, 188);
            graphics.FillEllipse(silhouetteShadow, 220, 248, 202, 318);
            graphics.FillEllipse(silhouette, -48, 376, 173, 220);
        }
        using (var scrim = new SolidBrush(Color.FromArgb(190, 0, 0, 0))) {
            graphics.FillRectangle(scrim, 0, 0, 390, 844);
        }
    }

    private static void DrawPanel(Graphics graphics) {
        using (var shadow = new SolidBrush(Color.FromArgb(110, 0, 0, 0)))
        using (var panel = new SolidBrush(Panel))
        using (var shadowPath = RoundedRectangle(new RectangleF(17, 92, 356, 666), 28f))
        using (var panelPath = RoundedRectangle(new RectangleF(18, 89, 354, 666), 28f)) {
            graphics.FillPath(shadow, shadowPath);
            graphics.FillPath(panel, panelPath);
        }
    }

    private static void DrawContent(
        Graphics graphics,
        Bitmap rook,
        FontFamily regular,
        FontFamily medium,
        FontFamily semiBold
    ) {
        using (var titleFont = new Font(semiBold, 22f, FontStyle.Regular, GraphicsUnit.Pixel))
        using (var bodyFont = new Font(regular, 14f, FontStyle.Regular, GraphicsUnit.Pixel))
        using (var eyebrowFont = new Font(medium, 12f, FontStyle.Regular, GraphicsUnit.Pixel))
        using (var timerFont = new Font(medium, 50f, FontStyle.Regular, GraphicsUnit.Pixel))
        using (var quoteFont = new Font(medium, 16f, FontStyle.Regular, GraphicsUnit.Pixel))
        using (var buttonFont = new Font(semiBold, 16f, FontStyle.Regular, GraphicsUnit.Pixel))
        using (var helperFont = new Font(regular, 12f, FontStyle.Regular, GraphicsUnit.Pixel))
        using (var white = new SolidBrush(White))
        using (var secondary = new SolidBrush(TextSecondary))
        using (var primaryButton = new SolidBrush(White))
        using (var secondaryButton = new SolidBrush(SecondaryButton))
        using (var buttonInk = new SolidBrush(Color.Black)) {
            var center = Centered();
            graphics.DrawString("SLEEP ROUTINE", eyebrowFont, secondary, new RectangleF(34, 115, 322, 18), center);
            graphics.DrawString("Tonight’s pause", titleFont, white, new RectangleF(34, 136, 322, 32), center);
            graphics.DrawString("Reels & Shorts are paused", bodyFont, secondary, new RectangleF(34, 171, 322, 22), center);

            graphics.DrawImage(rook, new Rectangle(89, 185, 212, 212));

            graphics.DrawString("UNTIL YOUR SCHEDULE ENDS", eyebrowFont, secondary, new RectangleF(34, 399, 322, 20), center);
            graphics.DrawString("02:14:08", timerFont, white, new RectangleF(28, 422, 334, 68), center);
            graphics.DrawString("You’ve got this.", quoteFont, white, new RectangleF(34, 508, 322, 26), center);

            FillButton(graphics, primaryButton, new RectangleF(38, 557, 314, 54), 16f);
            graphics.DrawString("Return to Rooko", buttonFont, buttonInk, new RectangleF(38, 557, 314, 54), center);

            FillButton(graphics, secondaryButton, new RectangleF(38, 624, 314, 54), 16f);
            graphics.DrawString("Cancel tonight", buttonFont, white, new RectangleF(38, 624, 314, 54), center);

            graphics.DrawString(
                "Skips tonight only. Your weekly schedule stays on.",
                helperFont,
                secondary,
                new RectangleF(32, 690, 326, 30),
                center
            );
        }
    }

    private static StringFormat Centered() {
        return new StringFormat {
            Alignment = StringAlignment.Center,
            LineAlignment = StringAlignment.Center,
            Trimming = StringTrimming.EllipsisCharacter,
        };
    }

    private static void FillButton(Graphics graphics, Brush brush, RectangleF bounds, float radius) {
        using (var path = RoundedRectangle(bounds, radius)) {
            graphics.FillPath(brush, path);
        }
    }

    private static GraphicsPath RoundedRectangle(RectangleF bounds, float radius) {
        var diameter = radius * 2;
        var path = new GraphicsPath();
        path.AddArc(bounds.X, bounds.Y, diameter, diameter, 180, 90);
        path.AddArc(bounds.Right - diameter, bounds.Y, diameter, diameter, 270, 90);
        path.AddArc(bounds.Right - diameter, bounds.Bottom - diameter, diameter, diameter, 0, 90);
        path.AddArc(bounds.X, bounds.Bottom - diameter, diameter, diameter, 90, 90);
        path.CloseFigure();
        return path;
    }
}
'@

[SleepRoutineBlockerMockup]::PrepareTransparentRook($rookReferencePath, $rookPath)

[SleepRoutineBlockerMockup]::Build(
    $rookPath,
    $regularFontPath,
    $mediumFontPath,
    $semiBoldFontPath,
    $outputPath
)

Write-Output "Wrote $outputPath"
