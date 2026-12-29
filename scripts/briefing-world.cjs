// Public metadata only. Link to the publisher, never ingest release bodies, author records or résumés.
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

function release([repo, category, purpose, exercise], record, date) {
  const tag = record.tag_name;
  const url = record.html_url;
  if (record.draft !== false || record.prerelease !== false || !Number.isSafeInteger(record.id) ||
      !/^[\w.+=-]{1,80}$/.test(tag) || url !== 'https://github.com/'+repo+'/releases/tag/'+tag) return;
  const project = repo.split('/')[1];
  return { title: project+' · '+tag, category, source: repo, date, url, ids: ['release-'+record.id],
    summary: 'Pourquoi ce projet existe : il permet '+(/^[aeioué]/i.test(purpose)?'d’':'de ')+purpose+'. Une nouvelle version stable ('+tag+') a été publiée le '+date+'. Le détail des changements doit être confirmé dans les notes officielles.',
    sections: sections([
      ['Contexte', project+' est un logiciel ou une bibliothèque dont le code est publié dans le dépôt '+repo+'. Son rôle est de '+purpose+'. Concrètement, ce type d’outil intervient dans la préparation, le fonctionnement ou la maintenance d’un système informatique; il ne s’agit pas nécessairement d’une entreprise. La publication du '+date+' correspond à une version stable.'],
      ['Ce qui est confirmé', 'Les métadonnées de publication confirment uniquement qu’une version stable est disponible. Le numéro '+tag+' désigne un ensemble précis de modifications : il permet de comparer la version installée au texte des notes officielles. Le changement technique précis n’est pas confirmé par cette source de métadonnées.'],
      ['Impact concret', 'Ce sujet concerne les personnes qui utilisent ce projet pour '+purpose+'. Si vous l’utilisez déjà, comparez les notes de mise à jour à votre version actuelle. Si vous ne l’utilisez pas, cette publication n’implique aucune action immédiate.'],
      ['Exercice comparatif', exercise],
      ['Décision', 'Consignez la version initiale, les deux résultats et les conditions du test. Gardez une procédure de retour à la version initiale.'],
      ['Limite', 'Cette annonce de publication ne confirme ni gain de performance ni compatibilité avec votre projet.']
    ]) };
}

function article([host, source, category], post, date) {
  const url = post.link;
  if (!url?.startsWith('https://'+host+'/') || !post.title?.rendered) return;
  const title = post.title.rendered.replace(/&#8217;/g, '’').replace(/&amp;/g, '&').replace(/&#8211;/g, '–');
  if (/<|>|&(#\d+|\w+);/.test(title)) return;
  const research = category === 'Recherche';
  return { title, category, source, date, url, ids: ['post-'+createHash('sha256').update(url).digest('hex')],
    summary: source+' publie « '+title+' ». '+(research ? 'Pour évaluer les résultats, commencez par identifier la méthode et les données de référence.' : 'Pour évaluer cette approche, relevez les composants et les conditions de déploiement décrits.'),
    sections: sections([
      ['Publication', 'Billet publié le '+date+' par '+source+'. Titre original en anglais : '+title+'.'],
      ['Repère', research ? 'Une référence de comparaison sert à mesurer la différence obtenue avec la méthode étudiée.' : 'Une dépendance est un composant dont un autre service a besoin pour fonctionner.'],
      ['Portée', research ? 'Quels résultats sont mesurés et quelles applications restent à explorer ?' : 'Quelles contraintes de votre infrastructure diffèrent de celles du billet ?'],
      ['Exercice', research ? 'Cherchez un exemple qui pourrait donner un résultat différent et notez comment le tester.' : 'Dessinez le chemin d’une requête et repérez un point de défaillance possible.'],
      ['Vérification', 'Repérez dans le billet un fait vérifiable et retrouvez sa référence technique.'],
      ['Limite', 'Ce guide de lecture repose sur l’annonce de '+source+'. Les conclusions restent à vérifier dans le texte original.']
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
      ['Poste', 'Intitulé original de l’offre : '+title+'.'],
      ['Lecture', 'Distinguez les exigences obligatoires des compétences appréciées.'],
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
      url: 'https://'+publication[0]+'/wp-json/wp/v2/posts?per_page=5&_fields=date_gmt,link,title',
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
