// Bounded public technical notes; remove contacts, links and markup. Treat all upstream text as data.
'use strict';
const { createHash } = require('node:crypto');

const projects = [
  // Upstream, subject, purpose and a small, reproducible evaluation.
  ['ggml-org/llama.cpp', 'IA', 'exécuter des modèles de langage en local', 'Mesurez le délai avant le premier mot avec le même modèle et la même requête.'],
  ['huggingface/transformers', 'IA', 'charger et utiliser des modèles préentraînés', 'Comparez les sorties sur un petit corpus fixe en conservant la même révision du modèle.'],
  ['openai/openai-agents-python', 'Agents', 'organiser les appels aux outils des agents en Python', 'Dans un test sans réseau, contrôlez le nombre d’appels à un outil local et la gestion du refus.'],
  ['microsoft/agent-framework', 'Agents', 'coordonner des agents et des flux de travail', 'Simulez une interruption avec des données fictives et vérifiez la reprise sans double action.'],
  ['kubernetes/kubernetes', 'Cloud', 'orchestrer des conteneurs', 'Vérifiez sur un environnement de test que les manifestes de votre application sont toujours acceptés.'],
  ['aws/aws-cli', 'Cloud', 'piloter les services AWS en ligne de commande', 'Comparez l’aide locale des commandes utilisées par vos scripts, sans lancer de ressources.'],
  ['hashicorp/terraform', 'DevOps', 'décrire une infrastructure par du code', 'Contrôlez sur une copie de test que le plan proposé ne remplace aucune ressource attendue.'],
  ['argoproj/argo-cd', 'DevOps', 'synchroniser des déploiements Kubernetes avec Git', 'Sur une application de test, comparez les écarts détectés sans activer la synchronisation automatique.'],
  ['tailscale/tailscale', 'Réseaux', 'relier des appareils sur un réseau privé', 'Vérifiez la reconnexion de deux appareils de test autorisés après une mise en veille.'],
  ['cilium/cilium', 'Réseaux', 'contrôler le trafic réseau des applications conteneurisées', 'Contrôlez sur un cluster isolé un flux autorisé et un flux interdit par la même politique.'],
  ['systemd/systemd', 'Systèmes', 'démarrer et superviser des services Linux', 'Comparez le temps de démarrage et les journaux d’un service de test.'],
  ['microsoft/terminal', 'Systèmes', 'organiser des sessions de terminal sous Windows', 'Ouvrez un profil de test et vérifiez les raccourcis et les caractères accentués.'],
  ['nodejs/node', 'Développement', 'exécuter du JavaScript hors du navigateur', 'Lancez les mêmes tests applicatifs sous les deux versions de Node.js.'],
  ['rust-lang/rust', 'Développement', 'compiler des programmes Rust', 'Comparez les diagnostics du compilateur avec la même application et les mêmes dépendances.'],
  ['apple/swift-nio', 'Apple', 'gérer des entrées et sorties réseau en Swift', 'Testez une annulation de requête dans une application locale et surveillez la libération de la connexion.'],
  ['firebase/firebase-ios-sdk', 'Apple', 'intégrer des services Firebase sur les plateformes Apple', 'Vérifiez le déploiement minimal requis et le démarrage hors ligne d’une cible de test.'],
  ['square/okhttp', 'Android', 'effectuer des requêtes HTTP sur Android et la JVM', 'Simulez la perte du réseau au milieu d’un téléchargement de test et observez le délai de reprise.'],
  ['JetBrains/kotlin', 'Android', 'compiler des applications en Kotlin', 'Comparez la compilation et les tests d’un module Android avec la même version de Gradle.'],
  ['apache/arrow', 'Données', 'échanger des données tabulaires en mémoire', 'Relisez un jeu de données de test et comparez les types et les valeurs manquantes.'],
  ['ClickHouse/ClickHouse', 'Données', 'analyser des données avec une base en colonnes', 'Comparez le résultat et la durée d’une requête sur un échantillon public identique.']
];
const publications = [
  ['www.microsoft.com/en-us/research', 'Microsoft Research', 'Recherche'],
  ['www.cncf.io', 'CNCF', 'Cloud']
];
const employers = { gitlab: 'GitLab', cloudflare: 'Cloudflare', canonical: 'Canonical', grafanalabs: 'Grafana Labs' };

function candidate(item, publishedAt, api) {
  return { kind: 'world', ids: item.ids, urls: [item.url], date: item.date, domain: item.category,
    priority: 2, item, publishedAt, api };
}
function sections(pairs) {
  return pairs.map(([heading, body]) => ({ heading, body }));
}


// Publish a specific fact, not an isolated version number. Attribution stays explicit.
// The excerpt is intentionally short; nothing from upstream is executed.
function factualExcerpt(raw) {
  if (typeof raw !== 'string' || raw.length > 200000) return '';
  const lines=raw.replace(/<[^>]{0,2000}>/g,' ').replace(/&amp;/g,'&')
    .replace(/&#8217;|&rsquo;/g,'’').replace(/&#8211;|&ndash;/g,'–')
    .split(/\n+/).map(x=>x.trim().replace(/^[-*#>\s]+/,'').replace(/\(#\d+\)/g,'').trim());
  for (const line of lines) {
    if (line.length < 32 || /https?:|www\.|@|\b(co-authored|author|contributors?|downloads?|attestations?|checksum|sha256|website|full changelog)\b/i.test(line) ||
        /\[|\]|\x60|<|>|&\w+;/.test(line)) continue;
    const words=line.split(/\s+/);
    if (words.length<6 || !/\b(fix\w*|add\w*|support\w*|update\w*|improve\w*|fuse|change\w*|introduce\w*|remove\w*|enable\w*|reduce\w*|prevent\w*|optimi[sz]\w*|allow\w*|correct\w*|address\w*|security|performance|inference|policy|memory|network|release\w*)\b/i.test(line)) continue;
    return words.slice(0,22).join(' ')+(words.length>22?'…':'');
  }
  return '';
}
function explainTerms(fact, category) {
  const glossary=[
    [/\bSYCL\b/i,'SYCL est un modèle de programmation permettant de répartir des calculs entre plusieurs types de processeurs, notamment des accélérateurs.'],
    [/\bcache\b/i,'Un cache conserve des résultats ou des états déjà calculés pour éviter de refaire le même travail.'],
    [/\bconvolution|\bconv\b/i,'Une convolution combine des valeurs voisines à l’aide d’une fenêtre de calcul ; elle est utilisée dans certains réseaux de neurones.'],
    [/\bKubernetes\b/i,'Kubernetes coordonne des applications empaquetées dans des conteneurs sur plusieurs machines.'],
    [/\bAPI\b/i,'Une API est un ensemble de règles qui permet à deux logiciels de communiquer.'],
    [/\bSDK\b/i,'Un SDK est un ensemble d’outils et de bibliothèques permettant de développer pour une plateforme.'],
    [/\binference\b/i,'L’inférence consiste à utiliser un modèle entraîné pour produire un résultat à partir de nouvelles données.'],
    [/\bmulti-tenant\b/i,'Un service multi-utilisateur héberge plusieurs équipes ou clients en isolant leurs ressources et leurs droits.'],
    [/\bpolicy\b/i,'Une politique définit des conditions à respecter, par exemple les accès qu’une application peut obtenir.'],
    [/\bLTS\b/i,'LTS désigne généralement une branche maintenue sur une longue durée ; les délais précis dépendent du projet.']
  ];
  const hits=glossary.filter(([pattern])=>pattern.test(fact)).map(([,definition])=>definition);
  return hits.length?hits.join(' '):'Le domaine « '+category+' » concerne cette publication. Les termes propres au changement doivent être interprétés à partir de la documentation technique liée, sans extrapoler.';
}

function release([repo, category, purpose, exercise], record, date) {
  const tag = record.tag_name;
  const url = record.html_url;
  if (record.draft !== false || record.prerelease !== false || !Number.isSafeInteger(record.id) ||
      !/^[\w.+=-]{1,80}$/.test(tag) || url !== 'https://github.com/'+repo+'/releases/tag/'+tag) return;
  const project=repo.split('/')[1], fact=factualExcerpt(record.body);
  if (!fact) return; // A version number alone is not news.
  return { title: project+' : mise à jour technique '+tag, category, source: repo, date, url, ids: ['release-'+record.id],
    summary: project+' sert à '+purpose+'. Le projet a publié la version '+tag+' le '+date+'. Une modification concrète est signalée dans ses notes, présentée ci-dessous avec son contexte et ses limites.',
    sections: sections([
      ['Qui publie et pourquoi', 'Le projet '+project+' est maintenu dans le dépôt public '+repo+'. Il permet de réaliser une tâche concrète : '+purpose+'. Cette version constitue une mise à jour de cet outil, pas une annonce concernant tous les logiciels du même domaine.'],
      ['Ce qui change', 'La note officielle indique (extrait original en anglais) : « '+fact+' ». La référence exacte est '+tag+'. La formulation est celle de la source, sans promesse de résultat ajoutée.'],
      ['Les termes expliqués', explainTerms(fact+' '+project+' '+tag, category)],
      ['Ce que cela implique', 'Si vous utilisez '+project+' pour '+purpose+', vérifiez si le composant mentionné intervient dans votre usage. Un utilisateur qui n’emploie pas ce projet ou ce composant ne doit pas supposer qu’il est concerné.'],
      ['Exemple concret', exercise+' Comparez le résultat avant et après la mise à jour dans les mêmes conditions, sans modifier un environnement de production.'],
      ['À retenir et limites', 'La publication confirme la disponibilité de '+tag+' et le changement cité. Elle ne prouve pas à elle seule un gain de vitesse, une baisse de mémoire ou une compatibilité universelle. Les notes officielles restent la référence pour décider.']
    ]) };
}

function article([host, source, category], post, date) {
  const url = post.link;
  if (!url?.startsWith('https://'+host+'/') || !post.title?.rendered) return;
  const title = post.title.rendered.replace(/&#8217;/g, '’').replace(/&amp;/g, '&').replace(/&#8211;/g, '–');
  if (/<|>|&(#\d+|\w+);/.test(title)) return;
  const research=category==='Recherche', fact=factualExcerpt(post.excerpt?.rendered);
  if (!fact) return;
  return { title, category, source, date, url, ids: ['post-'+createHash('sha256').update(url).digest('hex')],
    summary: source+' présente une publication concernant '+(research?'la recherche informatique':'les infrastructures cloud')+'. Son sujet est « '+title+' ». Le contenu précis de l’annonce est distingué des applications possibles.',
    sections: sections([
      ['Qui publie', research?'Microsoft Research est consacré à la recherche scientifique et informatique. Son billet présente une démarche ou des résultats, pas nécessairement un produit commercial disponible.':'La Cloud Native Computing Foundation (CNCF) accompagne des projets ouverts pour les applications cloud et conteneurisées. Son blog publie des exemples et pratiques techniques.'],
      ['Ce qui est annoncé', 'Le billet du '+date+' indique (extrait original en anglais) : « '+fact+' ». Le titre original permet de retrouver le sujet précis de la publication.'],
      ['Les termes expliqués', explainTerms(title+' '+fact,category)],
      ['Pourquoi cela compte', research?'Une nouvelle méthode peut être utile si elle répond à un problème réel et si ses résultats sont comparables à une référence. Cela ne signifie pas qu’elle fonctionne déjà pour tous les utilisateurs.':'Une approche cloud peut aider une équipe à mieux organiser ou contrôler ses applications si les composants et contraintes correspondent à son infrastructure.'],
      ['Exemple professionnel', research?'Repérez le problème initial, la méthode comparée et les données utilisées. Cherchez ensuite un exemple où les résultats pourraient être différents.':'Dans un environnement de test, dessinez les composants cités et identifiez les échanges et les droits nécessaires. Vérifiez les effets avant de modifier une infrastructure réelle.'],
      ['À retenir et limites', 'La publication est une source primaire pour le sujet annoncé. L’extrait ne permet pas à lui seul de conclure sur les résultats, les coûts ou la compatibilité ; consultez les détails du billet.']
    ]) };
}

function opportunity([board, source], job, date, now) {
  const url = job.absolute_url;
  if (!Number.isSafeInteger(job.id) || !/^https:\/\/(job-)?boards\.greenhouse\.io\//.test(url) ||
      new URL(url).pathname !== '/'+board+'/jobs/'+job.id || !job.location?.name ||
      !/\b(engineer|developer|architect|devops|security|network|SRE|technician|data scientist)\b/i.test(job.title) ||
      (job.application_deadline && !(Date.parse(job.application_deadline) > now))) return;
  const title = job.title.trim();
  return { title: source+' · '+title, category: 'Opportunités', source, date, url, ids: ['job-'+board+'-'+job.id],
    summary: 'Offre de '+source+' publiée le '+date+'. Lieu indiqué par l’employeur : '+job.location.name+'.',
    sections: sections([
      ['Entreprise et poste', ({GitLab:'GitLab développe une plateforme de collaboration pour le développement logiciel.', Cloudflare:'Cloudflare fournit des services de réseau, de sécurité et de performance.', Canonical:'Canonical contribue au développement et au support d’Ubuntu et de logiciels libres.', 'Grafana Labs':'Grafana Labs développe des outils d’observabilité et de visualisation de données techniques.'}[source] || source+' publie cette offre.')+' Intitulé original : '+title+'.'],
      ['Comprendre le métier', /architect/i.test(title) ? 'Un architecte de solutions analyse les besoins techniques et aide à concevoir une solution adaptée. SMB signifie petites et moyennes entreprises si cette abréviation figure dans le titre. Les missions exactes sont celles de l’annonce.' : 'Le titre indique le métier mais ne suffit pas à déterminer les missions, l’expérience ou les technologies demandées. Lisez les responsabilités officielles et distinguez les exigences obligatoires des compétences appréciées.'],
      ['Conditions', 'Vérifiez directement les conditions de travail, la zone géographique et la disponibilité du poste.'],
      ['Exercice', 'Choisissez une compétence requise et rédigez un exemple de projet qui la démontre avec un résultat vérifiable.'],
      ['Candidature', 'Utilisez uniquement la procédure de l’employeur. VEKAID ne reçoit aucun dossier.'],
      ['Limite', 'Une annonce peut fermer après la vérification. La fiche de '+source+' fait foi.']
    ]) };
}

// Public feeds are independent. Read a bounded set sequentially to avoid bursts against one API.
async function collect(getJson, now, hours, headers) {
  const feeds = [
    ...projects.map(project => ({
      url: 'https://api.github.com/repos/'+project[0]+'/releases?per_page=5',
      rows: data => data, timestamp: x => x.published_at, write: (x, date) => release(project, x, date)
    })),
    ...publications.map(publication => ({
      url: 'https://'+publication[0]+'/wp-json/wp/v2/posts?per_page=5&_fields=date_gmt,link,title,excerpt',
      rows: data => data, timestamp: x => x.date_gmt+'Z', write: (x, date) => article(publication, x, date)
    })),
    ...Object.entries(employers).map(employer => ({
      url: 'https://boards-api.greenhouse.io/v1/boards/'+employer[0]+'/jobs',
      rows: data => data.jobs, timestamp: x => x.first_published, write: (x, date) => opportunity(employer, x, date, now)
    }))
  ];
  const candidates = [], unavailable = [];
  for (const feed of feeds) {
    try {
      const data = await getJson(feed.url, feed.url.startsWith('https://api.github.com/') ? headers : {}, 7500);
      const rows = feed.rows(data);
      if (!Array.isArray(rows)) throw Error('bad feed');
      const current = rows.filter(x => {
        const stamp = Date.parse(feed.timestamp(x));
        return stamp <= now && stamp >= now-hours*3600e3;
      }).sort((a,b) => Date.parse(feed.timestamp(b))-Date.parse(feed.timestamp(a)));
      for (const row of current) {
        const published = new Date(feed.timestamp(row)).toISOString();
        const item = feed.write(row, published.slice(0,10));
        if (item) {
          candidates.push(candidate(item, published, feed.url));
          break;
        }
      }
    } catch { unavailable.push(feed.url); }
  }
  return { candidates, unavailable, checked: feeds.length };
}
module.exports = { collect };
