import AppKit
import WebKit

extension Board {
    func verify() async throws {
        guard demo else { exit(1) }
        try await Task.sleep(for: .milliseconds(300))
        _ = try await view.evaluateJavaScript("""
          if(document.querySelectorAll('article:not(.next)').length!==5 ||
             document.querySelectorAll('time').length!==7 ||
             document.querySelectorAll('.zero').length!==2 ||
             document.querySelectorAll('.pod').length!==4 ||
             !document.querySelector('.next').textContent.includes('Gemini weekly') ||
             !document.querySelector('.next .blocked') ||
             !$('status').textContent.includes('Demo') ||
             !$('stage').textContent.includes('Weekly resets in')) throw Error('Bad demo')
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
          if(skinName()!=='corsa'||document.querySelectorAll('.dial:not(.twin)').length!==3||document.querySelectorAll('.dial.twin').length!==4||readings()!==values)throw Error('Dial')
          if($('stage').scrollHeight>$('stage').clientHeight+1)throw Error('Dial overflow')
          $('skin').click()
          if(skinName()!=='rams'||document.querySelector('.dial')||readings()!==values)throw Error('Scale')
          if($('stage').scrollHeight>$('stage').clientHeight+1)throw Error('Scale overflow')
          const tileSizes=()=>[...document.querySelectorAll('article')].map(el=>[el.offsetWidth,el.offsetHeight]).flat().join('|')
          const lightSizes=tileSizes()
          document.dispatchEvent(new KeyboardEvent('keydown',{key:'s'}))
          if(skinName()!=='rams-black'||!$('skin').textContent.includes('Rams Black')||readings()!==values)throw Error('Rams Black')
          if(tileSizes()!==lightSizes||getComputedStyle(document.documentElement).colorScheme!=='dark')throw Error('Dark layout')
          if(getComputedStyle(document.querySelector('.n1 .ruler .cur.week'),'::before').content==='none')throw Error('Missing pointer')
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
          if([...document.querySelectorAll('i')].some(el=>el.textContent==='Test')||!$('stage').textContent.includes('<i>Test</i>')||!$('stage').textContent.includes('Awaiting update'))throw Error('Escaping')
          receive(Array(10).fill(row),'',false)
          if(document.querySelectorAll('.tiles article').length!==11)throw Error('Many accounts')
          lastSeen.clear()
          const real={provider:'Codex',name:'',windows:[{title:'Weekly',used:40,reset:new Date(Date.now()+864e5).toISOString()}]}
          receive([real],'',false)
          if(document.querySelector('.stale')||!$('status').textContent.includes('1 live'))throw Error('Fresh marked stale')
          receive([{...real,windows:[]}],'',false)
          if(!$('stage').textContent.includes('60%')||document.querySelector('.stale'))throw Error('Lost last reading')
          receive([{...real,windows:[{...real.windows[0],at:Date.now()-3*3600000}]}],'',false)
          if(!document.querySelector('.is-stale .stale')||!$('status').textContent.includes('1 stale'))throw Error('Stale marker')
          receive([],'CodexBar failed',false)
          if(!$('stage').textContent.includes('60%')||!$('status').textContent.includes('CodexBar failed'))throw Error('Kept readings on failure')
          const soon=new Date(Date.now()+864e5).toISOString()
          receive([{provider:'Claude',name:'Twin',windows:[{title:'Weekly',used:10,reset:soon},{title:'Weekly',used:20,reset:soon}]}],'',false)
          if(document.querySelector('.pod')||!$('stage').textContent.includes('90%')||!$('stage').textContent.includes('80%'))throw Error('Colliding windows')
          receive([{provider:'Antigravity',name:'Gap',windows:[{title:'Gemini weekly',used:90,reset:''},{title:'Gemini 5-hour',used:50,reset:''}]}],'',false)
          if(!document.querySelector('.pod')||!$('stage').textContent.includes('Reset time unavailable'))throw Error('Missing reset')
          const later=new Date(Date.now()+3*864e5).toISOString()
          receive([{provider:'Codex',name:'Edge',windows:[{title:'Weekly',used:0.4,reset:later}]},{provider:'Claude',name:'Over',windows:[{title:'Weekly',used:103,reset:later}]}],'',false)
          if($('stage').textContent.includes('100%')||!$('stage').textContent.includes('99%'))throw Error('Rounded to full')
          if([...document.querySelectorAll('[style*="-"]')].some(el=>/(left|width): *-/.test(el.getAttribute('style'))))throw Error('Out of range')
          const tileOf=()=>document.querySelector('.next')
          if(!/[A-Z][a-z]{2} [0-9]/.test(tileOf().querySelector('.deadline').textContent)||!tileOf().textContent.includes('Next unlock')||!tileOf().querySelector('.blocked'))throw Error('Unlock date')
          for(const [count,columns] of [[3,3],[4,2],[5,1],[6,3]]){
            lastSeen.clear()
            receive(Array.from({length:count},(_,i)=>({provider:'Codex',name:'Account '+(i+1),windows:[
              {title:'Weekly',used:40,reset:new Date(Date.now()+(i+2)*864e5).toISOString()},
              {title:'5-hour',used:0,reset:new Date(Date.now()+36e5).toISOString()}]})),'',false)
            const tiles=[...document.querySelectorAll('.tiles article')],next=tileOf(),later=next.querySelector('.later')
            const right=Math.max(...tiles.map(t=>t.getBoundingClientRect().right))
            if(next.getBoundingClientRect().right<right-1)throw Error('Next tile leaves a gap at '+count)
            if(Math.round(next.offsetWidth/tiles[0].offsetWidth)!==columns)throw Error('Next tile width at '+count)
            if((columns>1)!==Boolean(later?.offsetWidth))throw Error('Later list at '+count)
            if(later&&later.textContent.includes('5-hour'))throw Error('Unused 5-hour reset listed')
            if(next.scrollHeight>next.clientHeight+1)throw Error('Next tile overflow at '+count)
          }
          lastSeen.clear()
          receive([],'Setup needed',false)
          if($('stage').textContent!=='Setup needed')throw Error('Missing CLI')
        """)
        print("Passed demo, skins, layout, navigation, escaping and empty state checks")
        exit(0)
    }
}
