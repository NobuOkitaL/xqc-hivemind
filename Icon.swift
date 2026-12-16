import AppKit
let dir = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16,32,128,256,512] {
    for scale in 1...2 {
        let pixels = size * scale
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let k = CGFloat(pixels)/1024
        NSGraphicsContext.current!.cgContext.scaleBy(x: k, y: k)
        let shape = NSBezierPath(roundedRect: NSRect(x: 85,y: 85,width: 854,height: 854), xRadius: 196,yRadius: 196)
        NSGradient(starting: NSColor(srgbRed: 0.29,green: 0.24,blue: 0.53,alpha: 1), ending: NSColor(srgbRed: 0.06,green: 0.06,blue: 0.14,alpha: 1))!.draw(in: shape,angle: -65)
        let yellow = NSColor(srgbRed: 1, green: 0.81, blue: 0.29, alpha: 1)
        let purple = NSColor(srgbRed: 0.76, green: 0.64, blue: 1, alpha: 1)
        let lime = NSColor(srgbRed: 0.73, green: 1, blue: 0.38, alpha: 1)
        let black = NSColor(srgbRed: 0.06, green: 0.05, blue: 0.10, alpha: 1)
        func pixel(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: NSColor) {
            color.setFill()
            NSRect(x: 160 + x*44, y: 160 + (16-y-h)*44, width: w*44, height: h*44).fill()
        }
        for x in [0,11] { pixel(x,3,5,4,purple); pixel(x+1,2,3,1,.white); pixel(x+1,4,3,4,purple) }
        for x in [5,10] { pixel(x,1,1,4,yellow); pixel(x-1,0,2,1,yellow) }
        pixel(4,4,8,10,yellow); pixel(2,6,12,6,yellow); pixel(3,5,10,8,yellow)
        pixel(4,11,8,2,black); pixel(7,14,2,1,yellow)
        pixel(3,6,10,4,black); pixel(5,7,2,2,lime); pixel(9,7,2,2,lime)
        NSGraphicsContext.current = nil
        let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try rep.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent(name))
    }
}
