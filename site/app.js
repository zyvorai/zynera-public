(function(){
  var root=document.documentElement,KEY="zynera-theme",order=["system","light","dark"];
  function pref(){try{var v=localStorage.getItem(KEY);return v==="light"||v==="dark"?v:"system"}catch(e){return"system"}}
  function apply(p){root.setAttribute("data-pref",p);if(p==="system")root.removeAttribute("data-theme");else root.setAttribute("data-theme",p);
    var b=document.getElementById("theme");if(b){b.setAttribute("aria-label","Theme: "+p+". Activate to change.");b.title="Theme: "+p}}
  apply(pref());
  var tb=document.getElementById("theme");
  if(tb)tb.addEventListener("click",function(){var n=order[(order.indexOf(pref())+1)%3];
    try{n==="system"?localStorage.removeItem(KEY):localStorage.setItem(KEY,n)}catch(e){}apply(n)});
  var nav=document.querySelector(".nav");
  function sc(){nav.classList.toggle("scrolled",window.scrollY>8)}sc();window.addEventListener("scroll",sc,{passive:true});
  Array.prototype.forEach.call(document.querySelectorAll(".copy"),function(b){
    b.addEventListener("click",function(){var t=b.getAttribute("data-copy");
      function ok(){b.textContent="Copied";b.classList.add("done");setTimeout(function(){b.textContent="Copy";b.classList.remove("done")},1800)}
      if(navigator.clipboard&&navigator.clipboard.writeText){navigator.clipboard.writeText(t).then(ok,fb)}else fb();
      function fb(){var a=document.createElement("textarea");a.value=t;a.style.position="fixed";a.style.opacity="0";document.body.appendChild(a);a.select();try{document.execCommand("copy");ok()}catch(e){}document.body.removeChild(a)}
    })});
  var els=document.querySelectorAll(".rv");
  if("IntersectionObserver" in window){var io=new IntersectionObserver(function(es){es.forEach(function(e){if(e.isIntersecting){e.target.classList.add("in");io.unobserve(e.target)}})},{threshold:.12});
    els.forEach(function(e){io.observe(e)})}else els.forEach(function(e){e.classList.add("in")});
})();
