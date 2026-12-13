import AppKit
import WebKit

extension Board {
    func verify() async throws {
        guard demo else { exit(1) }
        try await Task.sleep(for: .milliseconds(300))
        _ = try await view.evaluateJavaScript("""
          if(document.querySelectorAll('article:not(.next)').length!==5 ||
             document.querySelectorAll('time').length!==8 ||
             document.querySelectorAll('.zero').length!==2 ||
             !document.querySelector('.next').textContent.includes('Gemini 5-hour') ||
             !$('status').textContent.includes('Demo') ||
             !$('stage').textContent.includes('Reset time unavailable')) throw Error('Bad demo')
          if($('stage').scrollHeight>$('stage').clientHeight+1)throw Error('Unexpected scroll')
          if(countdown(60000,0)!=='Under 1m'||countdown(3600000,0)!=='1h') throw Error('Rounding')
        """)
        let image = try await view.takeSnapshot(configuration:nil)
        let png = NSBitmapImageRep(data:image.tiffRepresentation!)!.representation(using:.png,properties:[:])!
        try png.write(to: URL(fileURLWithPath:".build/demo.png"))
        _ = try await view.evaluateJavaScript("""
          const readings=()=>[...document.querySelectorAll('strong,time')].map(el=>el.textContent).join('|')
          const values=readings()
          changeSkin('modern',false)
          document.dispatchEvent(new KeyboardEvent('keydown',{key:'s'}))
          if(skinName()!=='corsa'||document.querySelectorAll('.dial').length!==3||readings()!==values)throw Error('Dial')
          if($('stage').scrollHeight>$('stage').clientHeight+1)throw Error('Dial overflow')
          $('skin').click()
          if(skinName()!=='rams'||document.querySelector('.dial')||readings()!==values)throw Error('Scale')
          if($('stage').scrollHeight>$('stage').clientHeight+1)throw Error('Scale overflow')
          const tileSizes=()=>[...document.querySelectorAll('article')].map(el=>[el.offsetWidth,el.offsetHeight]).flat().join('|')
          const lightSizes=tileSizes()
          document.dispatchEvent(new KeyboardEvent('keydown',{key:'s'}))
          if(skinName()!=='rams-black'||!$('skin').textContent.includes('Rams Black')||readings()!==values)throw Error('Rams Black')
          if(tileSizes()!==lightSizes||getComputedStyle(document.documentElement).colorScheme!=='dark')throw Error('Dark layout')
          if(getComputedStyle(document.querySelector('.n1 .track div'),'::after').content==='none')throw Error('Missing pointer')
        """)
        let dark = try await view.takeSnapshot(configuration:nil)
        let darkPNG = NSBitmapImageRep(data:dark.tiffRepresentation!)!.representation(using:.png,properties:[:])!
        try darkPNG.write(to: URL(fileURLWithPath:".build/rams-black.png"))
        _ = try await view.evaluateJavaScript("""
          document.dispatchEvent(new KeyboardEvent('keydown',{key:'2'}))
          if(skinName()!=='rams-black')throw Error('View changed skin')
          $('skin').click()
          if(skinName()!=='modern'||current!==1)throw Error('Skin changed view')
          if(document.querySelectorAll('.comparison article').length!==5) throw Error('Compare')
          document.querySelectorAll('nav button')[2].click()
          if(document.querySelectorAll('.agenda .row').length!==10)throw Error('Resets')
          select(0)
          const row={provider:'<i>Test</i>',name:'A & B',windows:[{title:'Expired',used:100,reset:'2000-01-01'}]}
          receive([row],'',false)
          if(document.querySelector('i')||!$('stage').textContent.includes('Awaiting update'))throw Error('Escaping')
          receive(Array(10).fill(row),'',false)
          if(document.querySelectorAll('.tiles article').length!==11)throw Error('Many accounts')
          receive([],'Setup needed',false)
          if($('stage').textContent!=='Setup needed')throw Error('Missing CLI')
        """)
        print("Passed demo, skins, layout, navigation, escaping and empty state checks")
        exit(0)
    }
}
