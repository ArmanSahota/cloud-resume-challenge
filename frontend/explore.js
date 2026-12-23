(() => {
  const $ = id => document.getElementById(id);
  const motion = matchMedia('(prefers-reduced-motion: reduce)');
  function theme(light) {
    document.documentElement.classList.toggle('light',light);
    $('theme').textContent = light ? '☾' : '☀';
    $('theme').setAttribute('aria-label',light?'Switch to dark mode':'Switch to light mode');
  }
  try { theme(localStorage.getItem('theme')==='light'); } catch {}
  $('theme').onclick=()=>{
    theme(!document.documentElement.classList.contains('light'));
    try {localStorage.setItem('theme', document.documentElement.classList.contains('light')?'light':'dark');}catch{}
  };
  function progress(){
    $('progress').style.transform='scaleX('+Math.min(1,scrollY/Math.max(1,document.documentElement.scrollHeight-innerHeight))+')';
  }
  addEventListener('scroll',progress,{passive:true});
  addEventListener('resize',progress);
  progress();
  document.querySelectorAll('.seal').forEach(img=>{
    function loaded(){img.classList.toggle('loaded',img.naturalWidth>0);}
    img.onload=img.onerror=loaded;
    if(img.complete)loaded();
  });
  document.querySelectorAll('.project,.cert-card,.job').forEach(card=>{
    card.addEventListener('pointermove',event=>{
      if(motion.matches || event.pointerType!=='mouse') return;
      const rect=card.getBoundingClientRect();
      card.style.setProperty('--x',event.clientX-rect.left+'px');
      card.style.setProperty('--y',event.clientY-rect.top+'px');
    });
  });
  // Reuse the production client. Measuring the first message also includes network time.
  let started;
  const status=$('connection-status');
  function sync(){
    $('ws').textContent=status.textContent;
    started=status.textContent==='Live connection'?performance.now():undefined;
    $('elapsed').textContent='—';
  }
  sync();
  new MutationObserver(sync).observe(status,{childList:true,subtree:true});
  new MutationObserver(()=>{
    if($('visitor-count').textContent==='—')return;
    if(started!==undefined){
      $('elapsed').textContent=Math.round(performance.now()-started)+' ms';
      started=undefined;
    }
    $('received').textContent=new Date().toLocaleTimeString();
  }).observe($('visitor-count'),{childList:true,subtree:true});
  const repo='ArmanSahota/cloud-resume-challenge';
  async function deployment(){
    const response=await fetch('https://api.github.com/repos/'+repo+'/actions/runs?branch=main&status=success&per_page=30',{credentials:'omit'});
    if(!response.ok)return;
    const run=(await response.json()).workflow_runs.find(r=>r.name==='Cloud Resume CI/CD' && ['push','workflow_dispatch'].includes(r.event));
    if(!run)return;
    const jobs=await fetch(run.jobs_url,{credentials:'omit'});
    if(!jobs.ok)return;
    const list=(await jobs.json()).jobs;
    if(!['Deploy backend','Deploy frontend','Backend unit tests'].every(name=>list.some(j=>j.name===name&&j.conclusion==='success')))return;
    $('build').href=run.html_url;
    $('revision').textContent=run.head_sha.slice(0,7)+' · '+new Date(run.updated_at).toLocaleDateString()+' ↗';
    $('build').title='Tests and both deployment jobs passed';
  }
  if(location.protocol==='https:')deployment().catch(()=>{});

  // Each entry follows the order of the eight icons in its diagram, row by row.
  const guides={
    resume:[
      'Private S3|Stores the HTML, CSS, JavaScript and images. CloudFront signs requests to read these files.',
      'CloudFront|Serves cached assets over HTTPS and requests missing files from S3.',
      'Browser|Loads the portfolio and checks session storage to distinguish a first visit from a refresh.',
      'WebSocket client|Sends visit once per tab session and getCount on reconnection. A connection represents one open socket.',
      'Broadcast Lambda|Reads stream events and posts updated counts to connected clients through API Gateway.',
      'DynamoDB and Streams|Separate tables store the total and connection IDs. Changes on either stream trigger the broadcast function.',
      'Visitor and session functions|Connect and disconnect manage connection records. The visitor function increments or reads the total.',
      'API Gateway|Routes WebSocket actions to Lambda and delivers messages from the broadcast function to browsers.'
    ],
    assistant:[
      'Electron and Live2D|The desktop application displays the character and collects user input.',
      'HTTP API|Passes text and image requests to the backend.',
      'Claude Lambda|Builds the model request and can include retrieved context.',
      'Amazon Bedrock|Runs inference with Claude and returns the response.',
      'WebSocket API|Handles connection events separately from the HTTP model request.',
      'Connection Lambda|Records connection IDs in DynamoDB and removes disconnected sessions.',
      'Knowledge base|Optionally retrieves relevant passages for a question.',
      'OpenSearch|Indexes the vectors used for similarity search.'
    ],
    expenses:[
      'Google Drive|Holds the monthly CSV export.',
      'CSV retrieval|A tool fetches the file for the workflow.',
      'Expense analysis|LangGraph coordinates processing and passes the results to reporting.',
      'Bedrock and Claude|The model interprets the expense data for the summary.',
      'Gmail|Delivers the prepared report through an authorized account.',
      'Email report|Prepares the generated summary for delivery.',
      'Charts and summary|Turns the analysis into a visual report.',
      'Report files|Stores generated output for review.'
    ],
    market:[
      'Market data and news|Collects prices and articles for analysis.',
      'SQLite|Stores structured records for analysis and reporting.',
      'Bedrock embeddings|Converts text to numerical vectors.',
      'Qdrant|Indexes embeddings for semantic search.',
      'MCP tools|Expose news and pattern analysis to the workflow.',
      'Signal analysis|Combines records and tool outputs to evaluate simulated trades.',
      'Alpaca|Paper trading simulates orders without real funds.',
      'Dashboard|Matplotlib plots the simulation history.'
    ],
    food:[
      'Food images|The dataset includes 7,500 training and 2,500 test images.',
      'Preprocessing|Resizes inputs to 224 × 224 and rescales pixel values.',
      'Augmentation|Varies training examples to reduce dependence on a particular framing.',
      'CNN training|Convolutional layers learn patterns from labeled examples.',
      'Predicted class|Maps the selected index to a food label.',
      'Highest probability|Argmax selects the highest score even when confidence is low.',
      'Softmax|Produces a distribution over ten classes.',
      'Trained model|Uses the learned weights to score a new image.'
    ]
  };
  const dialog=$('explorer'),pins=$('pins');
  const orders={resume:[2,1,0,3,7,6,5,4,7,3],assistant:[0,1,2,6,7,3,4,5],expenses:[0,1,2,3,6,7,5,4],market:[0,1,2,3,4,5,6,7],food:[0,1,2,3,7,6,5,4]};
  let key,sequence,index,timer;
  function show(i){
    index=i;
    const node=sequence[i];
    const viewport=pins.parentElement;
    if(viewport.scrollWidth>viewport.clientWidth)viewport.scrollLeft=pins.children[node].offsetLeft-viewport.clientWidth/2;
    const [title,body]=guides[key][node].split('|');
    $('notes').querySelector('h3').textContent=title;
    $('notes').querySelector('p').textContent=key==='resume'&&i===9?'The browser receives the new totals and redraws the two counters. This walkthrough sends no traffic to AWS.':body;
    $('step').textContent=(i+1)+' / '+sequence.length;
    $('back').disabled=i===0;
    $('next').disabled=i===sequence.length-1;
    [...pins.children].forEach((b,n)=>b.setAttribute('aria-pressed',String(n===node)));
  }
  function stop(){
    clearInterval(timer);timer=null;
    $('play').textContent=key==='resume'?'Simulate a visit':'Play walkthrough';
  }
  function play(){
    if(timer){stop();return;}
    if(index===sequence.length-1)show(0);
    $('play').textContent='Pause';
    timer=setInterval(()=>{show(index+1);if(index===sequence.length-1)stop();},3400);
  }
  $('play').onclick=play;
  $('dismiss').onclick=()=>dialog.close();
  dialog.onclose=stop;
  $('back').onclick=()=>{stop();show(Math.max(0,index-1));};
  $('next').onclick=()=>{stop();show(Math.min(sequence.length-1,index+1));};
  document.querySelectorAll('.diagram-preview').forEach(link=>{
    link.addEventListener('click',e=>{
      if(!dialog.showModal||e.metaKey||e.ctrlKey||e.shiftKey||e.altKey)return;
      key=link.getAttribute('href').split('/').pop().split('.')[0];
      if(!guides[key])return;
      e.preventDefault();
      sequence=orders[key];
      $('diagram-title').textContent=link.closest('article').querySelector('h3').textContent;
      $('full').href=link.href;
      dialog.querySelector('img').src=link.href;
      pins.replaceChildren();
      guides[key].forEach((item,n)=>{
        const button=document.createElement('button');
        button.title=item.split('|')[0];
        button.setAttribute('aria-label',button.title);
        button.style.left=[13.2,37.7,62.3,86.8][n%4]+'%';
        button.style.top=(n<4?125:389)/550*100+'%';
        button.onclick=()=>{stop();show(sequence.indexOf(n));};
        button.onpointerenter=event=>{if(!timer&&event.pointerType==='mouse')show(sequence.indexOf(n));};
        pins.append(button);
      });
      stop();dialog.showModal();show(0);dialog.scrollTop=0;
      if(key==="resume"&&!motion.matches)play();
    });
  });
})();
