/* Interactive rendering uses the coordinate data prepared by R/widget.R. */
HTMLWidgets.widget({
  name: 'gait_widget', type: 'output',
  factory: function(el) {
    'use strict';
    var cleanup = function() {};
    var resize = function() {};
    function node(tag, cls, text) {
      var e = document.createElement(tag);
      if (cls) e.className = cls;
      if (text !== undefined) e.textContent = text;
      return e;
    }
    function finite(v) { return typeof v === 'number' && Number.isFinite(v); }
    function list(x) { return Array.isArray(x) ? x : (x == null ? [] : [x]); }
    function download(name, text, type) {
      var url = URL.createObjectURL(new Blob([text], {type: type}));
      var a = document.createElement('a'); a.href = url; a.download = name; a.click();
      setTimeout(function() { URL.revokeObjectURL(url); }, 1000);
    }
    return {
      renderValue: function(d) {
        cleanup(); el.replaceChildren(); el.dataset.ready = 'true';
        d.times = list(d.times); d.names = list(d.names); d.sides = list(d.sides);
        d.segments = list(d.segments); d.plates = list(d.plates); d.curves = list(d.curves);
        d.polygons = list(d.polygons);
        d.events = list(d.events); d.cycles = list(d.cycles); d.hidden = list(d.hidden);
        var fallback = el.previousElementSibling;
        if (!fallback || !fallback.classList.contains('gait-widget-fallback')) fallback = null;
        if (d.fallback_html) {
          if (fallback) fallback.remove();
          el.insertAdjacentHTML('beforebegin', d.fallback_html);
          fallback = el.previousElementSibling;
        }
        if (fallback) fallback.classList.remove('is-active');
        var start = node('button', 'gw-primary', 'Open interactive 3D view');
        start.type = 'button'; start.setAttribute('aria-expanded', 'false'); el.appendChild(start);
        var intro = node('p', 'gw-notes', 'Rotate, inspect and play this recording locally. The static preview and exact event table remain available.');
        el.appendChild(intro);
        var dead = false, started = false, playing = false, raf = 0, index = 0, busy = false, queued = null;
        var speed = 0.5, tickTime = 0, playStart = 0, playIndex = 0;
        var flags = {markers:true, labels:false, segments:true, surfaces:true, trail:true, plates:true, cop:true, forces:true, follow:d.options.follow};
        var forceScale = d.options.force_scale;
        var selectedPoint = -1, curveKind = d.curves.length ? 'model' : 'point';
        var selectedSide = 'both', sampleCount = d.times.length, pointCount = d.names.length;
        var plot, shell, slider, clock, play, curveHost, readout, selector, pointSelector, frameSelect;
        var curves = [], cursorNodes = [], lastTiming = [], measuredFrames = 0;
        var fixedCentre = [0,0,0];
        for (var c = 0; c < sampleCount; c++) { fixedCentre[0] += d.centres[c*3]/sampleCount; fixedCentre[1] += d.centres[c*3+1]/sampleCount; }
        var reducedMotion = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
        function point(f,p) {
          var off = (f * pointCount + p) * 3;
          return [d.positions[off], d.positions[off+1], d.positions[off+2]];
        }
        function confidence(f,p) {return d.confidence ? d.confidence[f*pointCount+p] : null;}
        function rgba(hex,opacity) {return 'rgba('+parseInt(hex.slice(1,3),16)+','+parseInt(hex.slice(3,5),16)+','+parseInt(hex.slice(5,7),16)+','+opacity+')';}
        function valid(p) { return p.every(finite); }
        function centre(f) { return flags.follow ? d.centres.slice(f*3,f*3+3) : fixedCentre; }
        function translated(p,f) { var cc=centre(f); return [p[0]-cc[0],p[1]-cc[1],p[2]]; }
        function nearest(t) {
          var lo=0, hi=sampleCount-1;
          while (lo<hi) { var m=Math.floor((lo+hi)/2); if (d.times[m]<t) lo=m+1; else hi=m; }
          return lo>0 && Math.abs(d.times[lo-1]-t)<Math.abs(d.times[lo]-t) ? lo-1 : lo;
        }
        function visibleSide(s) { return selectedSide==='both' || s==='centre' || s===selectedSide; }
        function trace(name, colour, mode, width) {
          return {type:'scatter3d', mode:mode||'lines', x:[], y:[], z:[], text:[], hovertext:[], customdata:[], name:name,
            line:{color:colour,width:width||5}, marker:{color:colour,size:4,opacity:1},
            textfont:{size:11,color:'#333'}, textposition:'top center',
            hovertemplate:'%{hovertext}<extra></extra>', connectgaps:false, showlegend:false};
        }
        function append(tr,p,text,id) {
          tr.x.push(p[0]); tr.y.push(p[1]); tr.z.push(p[2]); tr.text.push(text||'');tr.hovertext.push(text||''); tr.customdata.push(id==null?-1:id);
        }
        function blank(tr) { append(tr,[null,null,null]); }
        function prepare(f) {
          var sides=['left','right','centre'];
          var traces=sides.map(function(s){return trace(s+' segments',d.colours[s],'lines',s==='centre'?6:10);});
          traces=traces.concat(sides.map(function(s){
            var tr=trace(s+' points',d.colours[s],flags.labels?'markers+text':'markers');
            if (s==='right') tr.marker.symbol='diamond';
            return tr;
          }));
          d.segments.forEach(function(s){
            if (!flags.segments||!visibleSide(s.side)) return;
            var a=point(f,s.from),b=point(f,s.to);
            if (!valid(a)||!valid(b)) return;
            var tr=traces[sides.indexOf(s.side)];
            append(tr,translated(a,f),d.names[s.from],s.from); append(tr,translated(b,f),d.names[s.to],s.to); blank(tr);
          });
          d.names.forEach(function(n,p){
            if (!flags.markers||(d.hidden[p]&&p!==d.head)||!visibleSide(d.sides[p])) return;
            var a=point(f,p); if (!valid(a)) return;
            var txt=n+' · '+d.sides[p]+'<br>f '+a[0].toFixed(1)+' / l '+a[1].toFixed(1)+' / u '+a[2].toFixed(1)+' mm';
            if(d.confidence){var conf=confidence(f,p);txt+='<br>Reported confidence: '+(finite(conf)?conf.toFixed(3):'unknown');}
            var tr=traces[3+sides.indexOf(d.sides[p])];append(tr,translated(a,f),txt,p);if(flags.labels)tr.text[tr.text.length-1]=n;
          });
          if(d.confidence)traces.slice(3,6).forEach(function(tr,j){tr.marker.color=tr.customdata.map(function(p){var c=confidence(f,p);return rgba(d.colours[sides[j]],finite(c)?.2+.8*c:.45);});});
          traces[5].marker.size=traces[5].customdata.map(function(p){return p===d.head?13:4;});
          ['left','right'].forEach(function(s){
            var tr=trace(s+' heel path',d.colours[s],'lines',3), p=d.heels[s];
            if (flags.trail&&visibleSide(s)&&finite(p)&&p>=0) {
              var first=nearest(d.times[f]-d.options.trail);
              for (var k=first;k<=f;k++) {
                var a=point(k,p);
                if (d.breaks[k*pointCount+p]) blank(tr);
                if (!valid(a)) {blank(tr);continue;}
                a[2]=0; append(tr,translated(a,f),s+' heel · '+d.times[k].toFixed(3)+' s');
              }
            }
            traces.push(tr);
          });
          var pl=trace('Force plates','#aaa297','lines',3), fo=trace('Ground reaction force','#3d4549','lines',7), cop=trace('Centre of pressure','#3d4549','markers');
          cop.marker.size=6;
          d.plates.forEach(function(p){
            // R matrices arrive as arrays of rows: corners is 3 by 4.
            if (flags.plates) {
              for (var k=0;k<=p.corners[0].length;k++) {
                var j=k%p.corners[0].length; append(pl,translated([p.corners[0][j],p.corners[1][j],p.corners[2][j]],f),p.name);
              } blank(pl);
            }
            var a=p.cop.slice(f*3,f*3+3), v=p.force.slice(f*3,f*3+3);
            if (!valid(a)||!valid(v)) return;
            var txt=p.name+' · Fz '+p.fz[f].toFixed(1)+' N';
            if (flags.cop) append(cop,translated(a,f),txt+'<br>COP '+a[0].toFixed(1)+', '+a[1].toFixed(1)+' mm');
            if (flags.forces) {
              var tip=a.map(function(q,j){return q+v[j]*forceScale;});
              append(fo,translated(a,f),txt); append(fo,translated(tip,f),txt); blank(fo);
              var norm=Math.sqrt(v[0]*v[0]+v[1]*v[1]+v[2]*v[2]);
              if(norm>0){var u=v.map(function(q){return q/norm;}),head=Math.min(70,norm*forceScale*.25);[-1,1].forEach(function(sign){
                var wing=tip.map(function(q,j){return q-u[j]*head+(j===0?sign*head*.4:0);});
                append(fo,translated(wing,f),txt);append(fo,translated(tip,f),txt);blank(fo);
              });}
            }
          });
          traces.push(pl,fo,cop);
          var selected=trace('Selected point','#b86e00','markers');selected.marker={color:'#b86e00',size:8,symbol:'circle-open'};
          if(selectedPoint>=0){var sp=point(f,selectedPoint);if(valid(sp))append(selected,translated(sp,f),d.names[selectedPoint],selectedPoint);}
          traces.push(selected);
          d.polygons.forEach(function(pg){
            var pts=pg.vertices.map(function(p){return point(f,p);});
            var show=flags.surfaces&&visibleSide(pg.side)&&pts.every(valid);
            var ii=[],jj=[],kk=[];for(var k=1;k<pg.vertices.length-1;k++){ii.push(0);jj.push(k);kk.push(k+1);}
            var mesh={type:'mesh3d',name:pg.name,x:[],y:[],z:[],i:ii,j:jj,k:kk,
              color:d.colours[pg.side],opacity:pg.alpha,flatshading:true,hoverinfo:'skip',showlegend:false,
              lighting:{ambient:.8,diffuse:.4,specular:.1},text:[],hovertext:[],customdata:[]};
            if(show)pts.forEach(function(p){p=translated(p,f);mesh.x.push(p[0]);mesh.y.push(p[1]);mesh.z.push(p[2]);});
            traces.push(mesh);
          });
          return traces;
        }
        function camera(name) {
          var eyes={oblique:{x:1.18,y:-1.18,z:0.45},sagittal:{x:0,y:-1.7,z:0.12},frontal:{x:1.7,y:0,z:0.12},left_oblique:{x:1.18,y:1.18,z:0.45},right_oblique:{x:1.18,y:-1.18,z:0.45},top:{x:0,y:0,z:2}};
          return {eye:eyes[name]||eyes.oblique,up:name==='top'?{x:1,y:0,z:0}:{x:0,y:0,z:1},center:{x:0,y:0,z:-0.05}};
        }
        function axisRanges() {
          var low=[Infinity,Infinity,0], high=[-Infinity,-Infinity,0];
          for (var f=0;f<sampleCount;f++) for(var p=0;p<pointCount;p++) {
            var a=point(f,p); if(!valid(a)) continue; a=translated(a,f);
            for(var k=0;k<3;k++){low[k]=Math.min(low[k],a[k]); high[k]=Math.max(high[k],a[k]);}
          }
          d.plates.forEach(function(pl){
            for(var f=0;f<sampleCount;f++){
              var cc=centre(f),a=pl.cop.slice(f*3,f*3+3),v=pl.force.slice(f*3,f*3+3);
              var included=[];
              if(flags.cop&&valid(a))included.push(a);
              if(flags.forces&&valid(a)&&valid(v))included.push(a.map(function(q,j){return q+v[j]*forceScale;}));
              if(flags.plates)for(var j=0;j<pl.corners[0].length;j++)included.push([pl.corners[0][j],pl.corners[1][j],pl.corners[2][j]]);
              included.forEach(function(pt){pt=[pt[0]-cc[0],pt[1]-cc[1],pt[2]];for(var k=0;k<3;k++){low[k]=Math.min(low[k],pt[k]);high[k]=Math.max(high[k],pt[k]);}});
            }
          });
          for(var k=0;k<3;k++){if(!finite(low[k]))low[k]=0;if(!finite(high[k]))high[k]=1000;}
          var span=Math.max(high[2]-low[2],1000), mid=[(low[0]+high[0])/2,(low[1]+high[1])/2];
          return [[Math.min(low[0]-200,mid[0]-span*.6),Math.max(high[0]+200,mid[0]+span*.6)],
            [Math.min(low[1]-200,mid[1]-span*.4),Math.max(high[1]+200,mid[1]+span*.4)],[-40,high[2]+150]];
        }
        function fitRanges(){var r=axisRanges();return Plotly.relayout(plot,{'scene.xaxis.range':r[0],'scene.yaxis.range':r[1],'scene.zaxis.range':r[2]});}
        function layout() {
          var ranges=axisRanges();
          function ax(title,range) {return {title:{text:title,font:{size:11}},range:range,gridcolor:'#e4e0da',zerolinecolor:'#c6c0b7',showbackground:true,backgroundcolor:'#fbfaf7',tickfont:{size:10},nticks:4};}
          return {margin:{l:0,r:0,b:0,t:0},paper_bgcolor:'#fff',font:{family:'system-ui, sans-serif',color:'#444'},
            scene:{xaxis:ax('Forward (mm)',ranges[0]),yaxis:ax('Left (mm)',ranges[1]),zaxis:ax('Up (mm)',ranges[2]),
              aspectmode:'data',camera:camera('oblique'),dragmode:'orbit'},uirevision:'gait-view'};
        }
        function makeButton(text,fn,cls) {var b=node('button',cls,text);b.type='button';b.addEventListener('click',fn);return b;}
        function option(value,text) {var o=node('option','',text);o.value=value;return o;}
        function label(text,input) {var l=node('label','',text);l.appendChild(input);return l;}
        function stop(){playing=false;cancelAnimationFrame(raf);if(play){play.textContent='Play';play.setAttribute('aria-pressed','false');}}
        function status(f) {
          slider.value=f; slider.setAttribute('aria-valuetext',d.times[f].toFixed(3)+' seconds; source frame '+d.frames[f]);
          clock.textContent=d.times[f].toFixed(3)+' s · '+d.frames[f];
          cursorNodes.forEach(function(c){var xx=Number(c.dataset.left)+(d.times[f]-d.times[0])/(d.times[sampleCount-1]-d.times[0])*Number(c.dataset.width);c.setAttribute('x1',xx);c.setAttribute('x2',xx);});
          var info=curves.map(function(c){var v=c.values[f];return c.name+': '+(finite(v)?v.toFixed(2)+' '+c.unit:'missing');});
          if(d.confidence&&selectedPoint>=0&&curveKind==='point'){var conf=confidence(f,selectedPoint);info.push('Reported confidence: '+(finite(conf)?conf.toFixed(3):'unknown'));}
          readout.textContent=info.join('  ·  ')||'Pick a point to inspect its measured trajectory.';
          if (window.Shiny && HTMLWidgets.shinyMode) window.Shiny.setInputValue(el.id+'_time',d.times[f],{priority:'event'});
        }
        function draw(f) {
          f=Math.max(0,Math.min(sampleCount-1,Math.round(f))); index=f; status(f);
          if(busy){queued=f;return Promise.resolve();}
          busy=true; var began=performance.now(), traces=prepare(f);
          return Plotly.restyle(plot,{x:traces.map(function(t){return t.x;}),y:traces.map(function(t){return t.y;}),z:traces.map(function(t){return t.z;}),text:traces.map(function(t){return t.text;}),hovertext:traces.map(function(t){return t.hovertext;}),customdata:traces.map(function(t){return t.customdata;}),mode:traces.map(function(t){return t.mode||null;}),'marker.size':traces.map(function(t){return t.marker?t.marker.size:null;}),'marker.color':traces.map(function(t){return t.marker?t.marker.color:null;})}).then(function(){
            lastTiming.push(performance.now()-began);if(lastTiming.length>120)lastTiming.shift();measuredFrames++;
            el.dataset.frame=String(f);el.dataset.time=String(d.times[f]);
          }).catch(function(e){if(!dead)fail(e);}).finally(function(){busy=false;if(queued!==null&&!dead){var next=queued;queued=null;draw(next);}});
        }
        function loop(now){
          if(!playing||dead)return;
          var t=d.times[playIndex]+(now-playStart)/1000*speed;
          var lim=frameSelect.value==='all'?sampleCount-1:nearest(d.cycles[Number(frameSelect.value)].end_time);
          if(t>d.times[lim]){stop();draw(lim);return;}
          var f=nearest(t);if(f!==index&&!busy)draw(f);
          raf=requestAnimationFrame(loop);
        }
        function togglePlay(){
          if(playing){stop();return;}
          var a=0,b=sampleCount-1;
          if(frameSelect.value!=='all'){var cy=d.cycles[Number(frameSelect.value)];a=nearest(cy.start_time);b=nearest(cy.end_time);}
          if(index>=b||index<a){index=a;draw(a);}
          playing=true;play.textContent='Pause';play.setAttribute('aria-pressed','true');playStart=performance.now();playIndex=index;raf=requestAnimationFrame(loop);
        }
        function svgNode(tag,attrs,text){var n=document.createElementNS('http://www.w3.org/2000/svg',tag);Object.keys(attrs||{}).forEach(function(k){n.setAttribute(k,attrs[k]);});if(text!==undefined)n.textContent=text;return n;}
        function getCurves(){
          if(curveKind==='force')return d.plates.map(function(p,i){return {name:p.name+' vertical force',unit:'N',values:p.fz,side:'centre',colour:['#424242','#8c472e','#0072b2','#6b6b28'][i%4]};});
          if(curveKind==='point'){
            var p=selectedPoint>=0?selectedPoint:Math.max(0,d.names.indexOf('LHEE'));
            selectedPoint=p;pointSelector.value=String(p);
            return ['Forward','Left','Up'].map(function(name,k){return {name:d.names[p]+' '+name,unit:'mm',colour:['#454545','#8c472e','#0072b2'][k],values:d.times.map(function(_,f){return point(f,p)[k];}),breaks:d.times.map(function(_,f){return d.breaks[f*pointCount+p];})};});
          }
          return d.curves.filter(function(c){return visibleSide(c.side);});
        }
        function renderCurves(){
          curves=getCurves();curveHost.replaceChildren();cursorNodes=[];
          var groups={};curves.forEach(function(c){var key=c.unit||'value';if(!groups[key])groups[key]=[];groups[key].push(c);});
          Object.keys(groups).forEach(function(unit){
            var cc=groups[unit],vals=[];cc.forEach(function(c){c.values.forEach(function(v){if(finite(v))vals.push(v);});});
            if(!vals.length)return;
            var ymin=Math.min.apply(null,vals),ymax=Math.max.apply(null,vals),pad=Math.max(1,(ymax-ymin)*.1);ymin-=pad;ymax+=pad;
            var width=Math.max(280,curveHost.clientWidth-4),left=48,right=width-16,span=right-left;
            var legend=node('div','gw-curve-legend');cc.forEach(function(c){var entry=node('span','',c.name);entry.style.color=c.colour||d.colours[c.side]||'#444';legend.appendChild(entry);});curveHost.appendChild(legend);
            var svg=svgNode('svg',{viewBox:'0 0 '+width+' 128',class:'gw-curve',role:'img','aria-label':cc.map(function(c){return c.name;}).join(', ')+', '+unit+'. Click to select time.'});
            svg.appendChild(svgNode('title',{},cc.map(function(c){return c.name;}).join(', ')));
            function xx(t){return left+(t-d.times[0])/(d.times[sampleCount-1]-d.times[0])*span;}
            function yy(v){return 92-(v-ymin)/(ymax-ymin)*64;}
            [ymin,(ymax+ymin)/2,ymax].forEach(function(v){var y=yy(v);svg.appendChild(svgNode('line',{x1:left,x2:right,y1:y,y2:y,stroke:'#e8e4de'}));svg.appendChild(svgNode('text',{x:left-8,y:y+4,'text-anchor':'end',fill:'#555','font-size':11},v.toFixed(0)));});
            svg.appendChild(svgNode('text',{x:5,y:16,fill:'#555','font-size':11},unit));
            d.events.forEach(function(e){var x=xx(e.time);svg.appendChild(svgNode('line',{x1:x,x2:x,y1:25,y2:94,stroke:d.colours[e.side]||'#777','stroke-width':1,'stroke-dasharray':e.type==='foot_strike'?'3 3':'1 5',opacity:.45}));});
            cc.forEach(function(c,j){var path='',open=false;c.values.forEach(function(v,i){if(!finite(v)){open=false;return;}if(c.breaks&&c.breaks[i])open=false;path+=(open?'L':'M')+xx(d.times[i]).toFixed(2)+','+yy(v).toFixed(2);open=true;});
              svg.appendChild(svgNode('path',{d:path,fill:'none',stroke:c.colour||d.colours[c.side]||'#444','stroke-width':2,'stroke-dasharray':c.side==='right'?'6 2':''}));
              });
            [0,.25,.5,.75,1].forEach(function(k){var t=d.times[0]+k*(d.times[sampleCount-1]-d.times[0]);svg.appendChild(svgNode('text',{x:xx(t),y:113,'text-anchor':'middle',fill:'#555','font-size':11},t.toFixed(2)));});
            svg.appendChild(svgNode('text',{x:right,y:126,'text-anchor':'end',fill:'#555','font-size':10},'Time (s)'));
            var cursor=svgNode('line',{x1:xx(d.times[index]),x2:xx(d.times[index]),y1:24,y2:95,stroke:'#282828','stroke-width':1.5});cursor.dataset.left=left;cursor.dataset.width=span;svg.appendChild(cursor);cursorNodes.push(cursor);
            svg.addEventListener('pointerdown',function(e){var box=svg.getBoundingClientRect(),rx=(e.clientX-box.left)/box.width*width;var t=d.times[0]+(rx-left)/span*(d.times[sampleCount-1]-d.times[0]);stop();draw(nearest(t));});
            curveHost.appendChild(svg);
          });
          status(index);
        }
        function fail(e){
          stop();if(dead)return;queued=null;resize=function(){};start.disabled=false;start.textContent='Retry interactive 3D view';
          start.classList.remove('gw-hidden');start.setAttribute('aria-expanded','false');
          if(fallback)fallback.classList.remove('is-active');
          if(shell){shell.remove();shell=null;}
          el.querySelectorAll('.gw-error').forEach(function(n){n.remove();});
          var err=node('p','gw-error','The 3D renderer is unavailable. Use the static scene and exact event table above. '+(e&&e.message?e.message:''));el.appendChild(err);
          if(plot)Plotly.purge(plot);plot=null;started=false;
        }
        function activate(){
          if(started)return;started=true;start.disabled=true;
          el.querySelectorAll('.gw-error').forEach(function(n){n.remove();});
          if(shell){if(plot)Plotly.purge(plot);shell.remove();shell=null;}
          if(typeof Plotly==='undefined'){fail(new Error('Plotly did not load.'));return;}
          var canvas=document.createElement('canvas'),gl;
          try{gl=canvas.getContext('webgl')||canvas.getContext('experimental-webgl');}catch(e){gl=null;}
          if(!gl){fail(new Error('WebGL is disabled or not supported.'));return;}
          var lose=gl.getExtension('WEBGL_lose_context');if(lose)lose.loseContext();
          shell=node('section','gw-shell');shell.setAttribute('aria-label','Interactive gait inspection');el.appendChild(shell);
          var header=node('div','gw-header');header.appendChild(node('span','gw-title','One recording. One clock.'));
          var legend=node('div','gw-legend');['left','right'].forEach(function(s){var l=node('span','',s==='left'?'Left · circles':'Right · diamonds');l.style.setProperty('--side-colour',d.colours[s]);legend.appendChild(l);});header.appendChild(legend);shell.appendChild(header);
          var views=node('div','gw-bar');['sagittal','frontal','left_oblique','right_oblique','top'].forEach(function(v){var titles={sagittal:'Side',frontal:'Front',left_oblique:'Left oblique',right_oblique:'Right oblique',top:'Top'};views.appendChild(makeButton(titles[v],function(){Plotly.relayout(plot,{'scene.camera':camera(v)});}));});
          views.appendChild(makeButton('Reset view',function(){Plotly.relayout(plot,{'scene.camera':camera('oblique')});}));
          var side=document.createElement('select');side.setAttribute('aria-label','Anatomical side');[['both','Both sides'],['left','Left'],['right','Right']].forEach(function(v){side.appendChild(option(v[0],v[1]));});side.addEventListener('change',function(){selectedSide=side.value;draw(index);renderCurves();});views.appendChild(side);shell.appendChild(views);
          plot=node('div','gw-scene');plot.setAttribute('aria-label','Rotatable 3D skeleton. Use camera buttons for keyboard alternatives.');shell.appendChild(plot);
          plot.addEventListener('webglcontextlost',function(e){e.preventDefault();fail(new Error('Graphics context was lost.'));},true);
          var playback=node('div','gw-bar');play=makeButton('Play',togglePlay,'gw-primary');play.setAttribute('aria-pressed','false');playback.appendChild(play);
          playback.appendChild(makeButton('−1',function(){stop();draw(index-1);}));playback.lastChild.setAttribute('aria-label','Previous displayed frame');
          playback.appendChild(makeButton('+1',function(){stop();draw(index+1);}));playback.lastChild.setAttribute('aria-label','Next displayed frame');
          slider=document.createElement('input');slider.type='range';slider.min=0;slider.max=sampleCount-1;slider.value=0;slider.step=1;slider.className='gw-slider';slider.setAttribute('aria-label','Time in recording');slider.addEventListener('input',function(){stop();draw(Number(slider.value));});playback.appendChild(slider);
          clock=node('output','gw-clock');clock.setAttribute('aria-label','Time in seconds and original frame');playback.appendChild(clock);
          var speedSelect=document.createElement('select');speedSelect.setAttribute('aria-label','Playback speed');[.25,.5,1,2].forEach(function(s){speedSelect.appendChild(option(s,s+'×'));});speedSelect.value=speed;speedSelect.addEventListener('change',function(){stop();speed=Number(speedSelect.value);});playback.appendChild(speedSelect);shell.appendChild(playback);
          var options=node('details','gw-options');options.appendChild(node('summary','','Scene layers and force scale'));
          var toggles=node('div','gw-bar');Object.keys(flags).forEach(function(key){var inp=document.createElement('input');inp.type='checkbox';inp.checked=flags[key];inp.addEventListener('change',function(){flags[key]=inp.checked;if(['follow','forces','cop','plates'].indexOf(key)>=0)fitRanges();draw(index);});toggles.appendChild(label(key==='follow'?'Follow person':key[0].toUpperCase()+key.slice(1),inp));});
          var scale=document.createElement('input');scale.type='number';scale.min=.01;scale.step=.1;scale.value=forceScale;scale.style.width='65px';scale.addEventListener('change',function(){var s=Number(scale.value);if(finite(s)&&s>0){forceScale=s;fitRanges();draw(index);}});toggles.appendChild(label('Force mm/N',scale));options.appendChild(toggles);shell.appendChild(options);
          var selects=node('div','gw-bar');selector=document.createElement('select');selector.setAttribute('aria-label','Linked curve type');if(d.curves.length)selector.appendChild(option('model','Model curves'));if(d.plates.length)selector.appendChild(option('force','Plate forces'));selector.appendChild(option('point','Point trajectory'));selector.value=curveKind;selector.addEventListener('change',function(){curveKind=selector.value;renderCurves();});selects.appendChild(selector);
          pointSelector=document.createElement('select');pointSelector.setAttribute('aria-label','Point to inspect');d.names.forEach(function(n,i){pointSelector.appendChild(option(i,n));});pointSelector.addEventListener('change',function(){selectedPoint=Number(pointSelector.value);curveKind='point';selector.value='point';renderCurves();draw(index);});selects.appendChild(pointSelector);
          frameSelect=document.createElement('select');frameSelect.setAttribute('aria-label','Cycle playback interval');frameSelect.appendChild(option('all','Whole window'));d.cycles.forEach(function(c,i){frameSelect.appendChild(option(i,c.side+' cycle '+c.cycle+(c.valid?'':' · invalid: '+c.reason)));});frameSelect.addEventListener('change',function(){stop();if(frameSelect.value!=='all')draw(nearest(d.cycles[Number(frameSelect.value)].start_time));});selects.appendChild(frameSelect);
          var ev=document.createElement('select');ev.setAttribute('aria-label','Jump to an event');ev.appendChild(option('','Jump to event'));d.events.forEach(function(e,i){ev.appendChild(option(i,e.time.toFixed(3)+' s · '+e.side+' '+e.type.replace(/_/g,' ')+' · '+e.source));});ev.addEventListener('change',function(){if(ev.value!==''){stop();draw(nearest(d.events[Number(ev.value)].time));}});selects.appendChild(ev);shell.appendChild(selects);
          curveHost=node('div','gw-curves');shell.appendChild(curveHost);readout=node('div','gw-readout');readout.setAttribute('aria-live','off');shell.appendChild(readout);
          var exports=node('div','gw-bar');exports.appendChild(makeButton('Save scene PNG',function(){Plotly.downloadImage(plot,{format:'png',filename:'gait-scene',width:1400,height:1000});}));
          exports.appendChild(makeButton('Save view and data',function(){download('gait-view.json',JSON.stringify({scene:d,view:{time:d.times[index],frame:d.frames[index],camera:plot.layout.scene.camera,flags:flags,force_scale:forceScale,side:selectedSide,curve:curveKind,point:selectedPoint,speed:speed}},null,2),'application/json');}));
          exports.appendChild(makeButton('Curves CSV',function(){var csv='time_s,variable,unit,value\n';curves.forEach(function(c){c.values.forEach(function(v,i){csv+=d.times[i]+',"'+c.name.replace(/"/g,'""')+'","'+c.unit.replace(/"/g,'""')+'",'+(finite(v)?v:'')+'\n';});});download('gait-displayed-curves.csv',csv,'text/csv');}));shell.appendChild(exports);
          shell.appendChild(node('p','gw-notes',d.description+'. Drag to orbit; scroll to zoom. Pick a point or click a curve to inspect. Slider arrows step displayed frames; Home/End reach the window boundaries. Dashed curve = right side; dotted event lines retain exact times. '+(reducedMotion?'Reduced motion is enabled; playback remains manual.':'')));
          Plotly.newPlot(plot,prepare(index),layout(),{displayModeBar:false,responsive:true,scrollZoom:true,showLink:false}).then(function(){
            if(dead)return;start.classList.add('gw-hidden');intro.classList.add('gw-hidden');start.setAttribute('aria-expanded','true');if(fallback)fallback.classList.add('is-active');
            plot.on('plotly_click',function(e){if(!e.points.length)return;var p=e.points[0].customdata;if(finite(p)&&p>=0){selectedPoint=p;curveKind='point';selector.value='point';renderCurves();draw(index);}});
            renderCurves();el.dataset.rendered='true';
            el.gaitView={setFrame:draw,getState:function(){return{frame:index,time:d.times[index],playing:playing,render_ms:lastTiming.slice(),rendered_frames:measuredFrames,points:pointCount,samples:sampleCount};},play:togglePlay,pause:stop};
            resize=function(){if(plot&&!dead){Plotly.Plots.resize(plot);renderCurves();}};
          }).catch(fail);
        }
        start.addEventListener('click',activate);
        var observer=typeof ResizeObserver==='function'?new ResizeObserver(function(){resize();}):null;
        if(observer)observer.observe(el);
        var onVisibility=function(){if(document.hidden)stop();};document.addEventListener('visibilitychange',onVisibility);
        cleanup=function(){dead=true;stop();if(observer)observer.disconnect();document.removeEventListener('visibilitychange',onVisibility);if(plot&&typeof Plotly!=='undefined')Plotly.purge(plot);delete el.gaitView;};
      },
      resize: function() { resize(); }
    };
  }
});
