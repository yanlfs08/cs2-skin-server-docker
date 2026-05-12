require('dotenv').config();
const express  = require('express');
const session  = require('express-session');
const passport = require('passport');
const Steam    = require('passport-steam').Strategy;
const mysql    = require('mysql2/promise');
const path     = require('path');
const fs       = require('fs');

const app  = express();
const PORT = process.env.PORT || 3000;
const CSS_ADMINS_PATH = process.env.CSS_ADMINS_PATH || '/cs2-configs/admins.json';

function grantSkinAccess(steamid) {
  try {
    let admins = {};
    if (fs.existsSync(CSS_ADMINS_PATH)) admins = JSON.parse(fs.readFileSync(CSS_ADMINS_PATH, 'utf8'));
    if (!admins[steamid]) {
      admins[steamid] = { identity: steamid, immunity: 0, flags: ['@wp/user'] };
      fs.writeFileSync(CSS_ADMINS_PATH, JSON.stringify(admins, null, 2));
      console.log(`[SkinAccess] @wp/user → ${steamid}`);
    }
  } catch (e) { console.warn(`[SkinAccess] ${e.message}`); }
}

let pool;
async function initDB() {
  for (let i = 12; i > 0; i--) {
    try {
      pool = mysql.createPool({ host: process.env.MYSQL_HOST||'mysql', port: Number(process.env.MYSQL_PORT)||3306, user: process.env.MYSQL_USER, password: process.env.MYSQL_PASSWORD, database: process.env.MYSQL_DATABASE, waitForConnections: true, connectionLimit: 10 });
      await pool.query('SELECT 1');
      console.log('✅ MySQL conectado');
      return;
    } catch { console.log(`⏳ MySQL... (${i})`); await new Promise(r=>setTimeout(r,5000)); }
  }
  throw new Error('MySQL indisponível');
}

passport.serializeUser((u,d)=>d(null,u));
passport.deserializeUser((u,d)=>d(null,u));
passport.use(new Steam({ returnURL:`${process.env.APP_URL}/auth/steam/return`, realm:process.env.APP_URL, apiKey:process.env.STEAM_API_KEY },
  (_,profile,done)=>done(null,{steamid:profile.id,displayName:profile.displayName,avatar:profile.photos?.[2]?.value||''})
));

app.use(express.json());
app.use(express.static(path.join(__dirname,'public')));
app.use(session({secret:process.env.SESSION_SECRET||'dev',resave:false,saveUninitialized:false,cookie:{maxAge:604800000,sameSite:'lax'}}));
app.use(passport.initialize());
app.use(passport.session());

const auth = (q,r,n)=>q.isAuthenticated()?n():r.status(401).json({error:'Não autenticado'});
const own  = (q,r,n)=>q.user.steamid===q.params.steamid?n():r.status(403).json({error:'Acesso negado'});

app.get('/auth/steam', passport.authenticate('steam'));
app.get('/auth/steam/return', passport.authenticate('steam',{failureRedirect:'/'}), (q,r)=>{ grantSkinAccess(q.user.steamid); r.redirect('/'); });
app.post('/auth/logout', (q,r)=>q.logout(()=>r.json({ok:true})));
app.get('/api/me', (q,r)=>r.json(q.isAuthenticated()?q.user:null));

app.get('/api/skins/:steamid', auth, own, async(q,r)=>{
  try { const [[skins],[knife],[gloves]]=await Promise.all([pool.query('SELECT * FROM wp_player_skins WHERE steamid=?',[q.params.steamid]),pool.query('SELECT * FROM wp_player_knife WHERE steamid=?',[q.params.steamid]),pool.query('SELECT * FROM wp_player_gloves WHERE steamid=?',[q.params.steamid])]); r.json({skins,knife:knife[0]||null,gloves:gloves[0]||null}); }
  catch(e){r.status(500).json({error:'DB error'});}
});
app.put('/api/skins/:steamid/weapon', auth, own, async(q,r)=>{
  const{weapon_defindex,weapon_paint_id=0,weapon_wear=0,weapon_seed=0,weapon_stattrak=0,weapon_nametag=''}=q.body;
  if(!weapon_defindex)return r.status(400).json({error:'weapon_defindex required'});
  try{await pool.query('INSERT INTO wp_player_skins(steamid,weapon_defindex,weapon_paint_id,weapon_wear,weapon_seed,weapon_stattrak,weapon_stattrak_count,weapon_nametag)VALUES(?,?,?,?,?,?,0,?)ON DUPLICATE KEY UPDATE weapon_paint_id=VALUES(weapon_paint_id),weapon_wear=VALUES(weapon_wear),weapon_seed=VALUES(weapon_seed),weapon_stattrak=VALUES(weapon_stattrak),weapon_nametag=VALUES(weapon_nametag)',[q.params.steamid,weapon_defindex,weapon_paint_id,Math.min(Math.max(parseFloat(weapon_wear),0),1),parseInt(weapon_seed),weapon_stattrak?1:0,weapon_nametag]);r.json({ok:true});}
  catch(e){r.status(500).json({error:'DB error'});}
});
app.put('/api/skins/:steamid/knife', auth, own, async(q,r)=>{
  const{knife}=q.body; if(!knife)return r.status(400).json({error:'knife required'});
  try{await pool.query('INSERT INTO wp_player_knife(steamid,knife)VALUES(?,?)ON DUPLICATE KEY UPDATE knife=VALUES(knife)',[q.params.steamid,knife]);r.json({ok:true});}catch(e){r.status(500).json({error:'DB error'});}
});
app.put('/api/skins/:steamid/gloves', auth, own, async(q,r)=>{
  const{weapon_defindex=0,weapon_paint_id=0,weapon_wear=0,weapon_seed=0}=q.body;
  try{await pool.query('INSERT INTO wp_player_gloves(steamid,weapon_defindex,weapon_paint_id,weapon_wear,weapon_seed)VALUES(?,?,?,?,?)ON DUPLICATE KEY UPDATE weapon_defindex=VALUES(weapon_defindex),weapon_paint_id=VALUES(weapon_paint_id),weapon_wear=VALUES(weapon_wear),weapon_seed=VALUES(weapon_seed)',[q.params.steamid,weapon_defindex,weapon_paint_id,Math.min(Math.max(parseFloat(weapon_wear),0),1),parseInt(weapon_seed)]);r.json({ok:true});}catch(e){r.status(500).json({error:'DB error'});}
});
app.delete('/api/skins/:steamid/weapon/:defindex', auth, own, async(q,r)=>{
  try{await pool.query('DELETE FROM wp_player_skins WHERE steamid=? AND weapon_defindex=?',[q.params.steamid,q.params.defindex]);r.json({ok:true});}catch(e){r.status(500).json({error:'DB error'});}
});
app.delete('/api/skins/:steamid/reset', auth, own, async(q,r)=>{
  try{await Promise.all([pool.query('DELETE FROM wp_player_skins WHERE steamid=?',[q.params.steamid]),pool.query('DELETE FROM wp_player_knife WHERE steamid=?',[q.params.steamid]),pool.query('DELETE FROM wp_player_gloves WHERE steamid=?',[q.params.steamid])]);r.json({ok:true});}catch(e){r.status(500).json({error:'DB error'});}
});

app.get('*',(_,r)=>r.sendFile(path.join(__dirname,'public','index.html')));

initDB().then(()=>app.listen(PORT,()=>console.log(`🎮 CS2 Skin Manager → :${PORT}`))).catch(e=>{console.error(e.message);process.exit(1);});
