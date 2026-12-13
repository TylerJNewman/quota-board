import AppKit
for scale in [1,2] {
    for side in [16,32,128,256,512] {
        let n = side*scale
        let bmp = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:n,pixelsHigh:n,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bmp)
        NSGraphicsContext.current!.cgContext.scaleBy(x:CGFloat(n)/1024,y:CGFloat(n)/1024)
        func square(_ x:CGFloat,_ y:CGFloat,_ size:CGFloat,_ radius:CGFloat,_ color:NSColor) {
            color.setFill()
            NSBezierPath(roundedRect:NSRect(x:x,y:y,width:size,height:size),xRadius:radius,yRadius:radius).fill()
        }
        square(76,76,872,217,NSColor(white:0.105,alpha:1))
        let mint=NSColor(srgbRed:0.39,green:0.86,blue:0.70,alpha:1)
        square(225,545,254,58,mint)
        square(545,545,254,58,mint)
        square(225,225,254,58,mint)
        square(545,225,254,58,NSColor(srgbRed:0.46,green:0.67,blue:0.98,alpha:1))
        NSGraphicsContext.restoreGraphicsState()
        let suffix = scale==1 ? "" : "@2x"
        try bmp.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:".build/Board.iconset/icon_\(side)x\(side)\(suffix).png"))
    }
}
