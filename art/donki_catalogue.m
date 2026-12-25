// Build from the MapleBay root on macOS after rendering the market_icons portraits.
// clang -fobjc-arc -framework Cocoa art/donki_catalogue.m -o /tmp/donki-catalogue && /tmp/donki-catalogue
#import <Cocoa/Cocoa.h>

static const CGFloat cell = 360, row = 347, gutter = 72, margin = 60;
static const CGFloat header = 216, band = 786;
static const unsigned ink = 0x1a1a1e, grey = 0x67625b, line = 0xe6dcc8;
static CGFloat height;

static NSColor *color(unsigned rgb) {
    return [NSColor colorWithSRGBRed:((rgb >> 16) & 255) / 255.
                              green:((rgb >> 8) & 255) / 255.
                               blue:(rgb & 255) / 255. alpha:1];
}

// All layout coordinates refer to the top left of the page.
static NSRect box(CGFloat x, CGFloat y, CGFloat w, CGFloat h) {
    return NSMakeRect(x, height - y - h, w, h);
}

static void bar(CGFloat x, CGFloat y, CGFloat w, CGFloat h, unsigned rgb) {
    [color(rgb) setFill];
    NSRectFill(box(x, y, w, h));
}

static NSAttributedString *label(NSString *text, NSString *family, CGFloat size,
                                 unsigned rgb, CGFloat tracking) {
    NSFont *font = [NSFont fontWithName:family size:size] ?: [NSFont boldSystemFontOfSize:size];
    return [[NSAttributedString alloc] initWithString:text attributes:@{
        NSFontAttributeName:font, NSForegroundColorAttributeName:color(rgb),
        NSKernAttributeName:@(tracking)
    }];
}

static CGFloat print(NSAttributedString *s, CGFloat x, CGFloat y, BOOL centered) {
    NSSize size = s.size;
    CGFloat left = round(x - (centered ? size.width / 2 : 0));
    [s drawAtPoint:NSMakePoint(left, round(height - y - size.height / 2))];
    return left + size.width;
}

static void image(NSString *path, NSRect frame, BOOL product) {
    NSImage *im = [[NSImage alloc] initWithContentsOfFile:path];
    NSCAssert(im && im.valid, @"Missing or invalid artwork at %@", path);
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext.imageInterpolation = NSImageInterpolationHigh;
    if (product) {
        NSShadow *shadow = [NSShadow new];
        shadow.shadowOffset = NSMakeSize(1, -8);
        shadow.shadowBlurRadius = 10;
        shadow.shadowColor = [color(0x532805) colorWithAlphaComponent:0.16];
        [shadow set];
    } else {
        // The logo's outer black bleed blends into the masthead.
        NSRectClip(NSInsetRect(frame, 2, 2));
    }
    [im drawInRect:frame];
    [NSGraphicsContext restoreGraphicsState];
}

static void product(NSDictionary *item, NSString *department, CGFloat x, CGFloat y) {
    NSString *path = [NSString stringWithFormat:@"assets/venues/donki/products/%@/%@.png",
                      department, item[@"id"]];
    image(path, box(x - 124, y - 124, 248, 248), YES);
    NSAttributedString *name = label(item[@"zh"], @"PingFangSC-Semibold", 35, ink, 1);
    NSAttributedString *price = label([@"$" stringByAppendingString:[item[@"price"] stringValue]],
                                      @"AvenirNext-Bold", 35, 0xc92b24, -0.5);
    NSAttributedString *english = label(item[@"en"], @"AvenirNext-Medium", 27, grey, 0);
    CGFloat width = name.size.width + 16 + price.size.width;
    NSCAssert(MAX(width, english.size.width) <= cell - 24, @"Oversized caption on %@", item[@"id"]);
    CGFloat end = print(name, x - width / 2, y + 145, NO);
    print(price, end + 16, y + 146, NO);
    print(english, x, y + 187, YES);
}

static void section(NSDictionary *dept, NSInteger index, CGFloat x, CGFloat y) {
    // Match SECTIONS in art/donki_hall.py.
    NSDictionary *colors = @{@"deli":@0xed1329, @"sweets":@0xfc3383, @"drinks":@0x2153ca,
                             @"noodles":@0xfe7622, @"beauty":@0xb92575, @"tech":@0x109dd7,
                             @"toys":@0x713bc5, @"travel":@0x15766e};
    NSNumber *accent = colors[dept[@"id"]];
    NSCAssert(accent, @"Missing department color for %@", dept[@"id"]);
    NSString *number = [NSString stringWithFormat:@"%02ld", (long)index + 1];
    bar(x, y - 27, 78, 54, accent.unsignedIntValue);
    print(label(number, @"AvenirNext-Heavy", 32, 0xffffff, 1), x + 39, y, YES);
    CGFloat right = print(label(dept[@"zh"], @"PingFangSC-Semibold", 45, ink, 1), x + 100, y, NO);
    right = print(label(dept[@"en"], @"AvenirNext-Bold", 27, grey, 2), right + 23, y + 3, NO);
    bar(right + 24, y, x + 4 * cell - right - 24, 2, 0xdacdb2);

    NSArray *items = dept[@"items"];
    NSCAssert(items.count == 8, @"Expected two rows of four products in %@", dept[@"id"]);
    for (NSInteger i = 0; i < 8; i++) {
        CGFloat left = x + (i % 4) * cell;
        CGFloat top = y + 47 + (i / 4) * row;
        if (i % 4) bar(left, top + 14, 2, row - 39, line);
        if (i >= 4) bar(left + 20, top - 5, cell - 40, 2, line);
        product(items[i], dept[@"id"], left + cell / 2, top + 121);
    }
}

int main(void) {
    @autoreleasepool {
        NSData *data = [NSData dataWithContentsOfFile:@"data/donki.json"];
        NSCAssert(data, @"Run this program from the MapleBay root.");
        NSError *error = nil;
        NSArray *stock = [NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
        NSCAssert(stock.count && stock.count % 2 == 0, @"Expected pairs of departments. %@", error);
        CGFloat width = margin * 2 + cell * 8 + gutter;
        height = header + band * (stock.count / 2) + 66;
        NSBitmapImageRep *bitmap = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
            pixelsWide:width pixelsHigh:height bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES
            isPlanar:NO colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
        [NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithBitmapImageRep:bitmap]];
        bar(0, 0, width, height, 0xfffaf0);
        bar(0, 0, width, header, 0x000000);
        bar(0, header, width, 10, 0xffb400);
        print(label(@"MAPLE BAY    /    PRODUCT CATALOGUE", @"AvenirNext-Bold", 26, 0xffb400, 3),
              margin + 5, 54, NO);
        print(label(@"便利店商品图鉴", @"PingFangSC-Semibold", 82, 0xffffff, 4), margin, 135, NO);
        image(@"art/donki_logo.png", box(width - margin - 282, 8, 300, 200), NO);
        for (NSUInteger i = 0; i < stock.count; i++) {
            CGFloat x = margin + (i % 2) * (4 * cell + gutter);
            CGFloat y = header + 76 + (i / 2) * band;
            section(stock[i], i, x, y);
        }
        bar(margin, height - 31, width - 2 * margin, 5, ink);
        NSString *dir = @"docs/previews/donki";
        NSString *path = [dir stringByAppendingPathComponent:@"catalogue.png"];
        NSData *png = [bitmap representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
        if (![NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES
                                                     attributes:nil error:&error] ||
            ![png writeToFile:path options:NSDataWritingAtomic error:&error]) {
            NSLog(@"Unable to save %@. %@", path, error);
            return 1;
        }
        NSLog(@"Wrote %@ (%ld products)", path, (long)stock.count * 8);
    }
}
