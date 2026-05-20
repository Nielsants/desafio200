const admin = require('firebase-admin');

admin.initializeApp({
  projectId:
    process.env.GCLOUD_PROJECT ||
    process.env.GOOGLE_CLOUD_PROJECT ||
    'desafio-200',
});

const firestore = admin.firestore();
const FONTE_CONTADOR_DIRETO = 'contador_direto';

function textoLimpo(valor) {
  return String(valor ?? '').trim();
}

function primeiroTextoNaoVazio(...valores) {
  for (const valor of valores) {
    const texto = textoLimpo(valor);
    if (texto) return texto;
  }
  return '';
}

function inteiroOuNulo(valor) {
  if (typeof valor === 'number' && Number.isFinite(valor)) {
    return Math.trunc(valor);
  }
  if (typeof valor === 'string' && valor.trim().length > 0) {
    const numero = Number.parseInt(valor.trim(), 10);
    return Number.isNaN(numero) ? null : numero;
  }
  return null;
}

function nivelMedalhaParaDepositos(depositosMarcados) {
  if (depositosMarcados >= 200) return 5;
  if (depositosMarcados >= 150) return 4;
  if (depositosMarcados >= 100) return 3;
  if (depositosMarcados >= 50) return 2;
  return 1;
}

function quantidadeDepositosNoHistorico(data) {
  const quantidadeExplicita =
    inteiroOuNulo(data.quantidadeDepositosMarcados) ??
    inteiroOuNulo(data.quantidadeIndicesMarcados);
  if (quantidadeExplicita != null) {
    return Math.max(0, quantidadeExplicita);
  }

  if (data.marcouIndice !== true) {
    return 0;
  }

  const tipo = textoLimpo(data.tipo).toLowerCase();
  if (tipo === 'distribuicao') {
    const descricao = textoLimpo(data.descricao);
    const match = /^(\d+)/.exec(descricao);
    if (match) {
      const quantidade = Number.parseInt(match[1], 10);
      if (Number.isFinite(quantidade) && quantidade > 0) {
        return quantidade;
      }
    }
  }

  return 1;
}

function historicoPertenceAoUsuario(data, uidUsuario) {
  const uidLimpo = textoLimpo(uidUsuario);
  if (!uidLimpo) return true;

  const uidHistorico = primeiroTextoNaoVazio(
    data.uid,
    data.autorUid,
    data.participanteUid,
  );

  return !uidHistorico || uidHistorico === uidLimpo;
}

function chaveResumoPerfilDoDesafio(data, docId) {
  const idLimpo = textoLimpo(docId);
  const codigoIdentificacao = primeiroTextoNaoVazio(
    data.codigoIdentificacao,
    data.desafioOrigemId,
    data.codigoCompartilhado,
    docId,
  );
  const eCompartilhado =
    data.desafioCompartilhado === true || textoLimpo(data.codigoCompartilhado);

  return `${eCompartilhado ? 'shared' : 'local'}:${codigoIdentificacao || idLimpo}`;
}

function desafioEhLocalParaResumo(data) {
  return data.desafioCompartilhado !== true && !textoLimpo(data.codigoCompartilhado);
}

async function calcularDepositosMarcadosLegado(uid) {
  const desafiosSnap = await firestore
    .collection('usuarios')
    .doc(uid)
    .collection('desafios')
    .get();

  const desafiosPorChave = new Map();
  for (const doc of desafiosSnap.docs) {
    const dados = doc.data() || {};
    const chave = chaveResumoPerfilDoDesafio(dados, doc.id);
    if (!desafiosPorChave.has(chave)) {
      desafiosPorChave.set(chave, []);
    }
    desafiosPorChave.get(chave).push({ id: doc.id, data: dados });
  }

  let depositosMarcados = 0;
  for (const desafiosDoMesmoGrupo of desafiosPorChave.values()) {
    let melhorHistorico = 0;
    let melhorTotalLocal = 0;
    let temDesafioLocal = false;
    let temDesafioCompartilhado = false;

    for (const desafio of desafiosDoMesmoGrupo) {
      if (
        desafio.data.desafioCompartilhado === true ||
        textoLimpo(desafio.data.codigoCompartilhado)
      ) {
        temDesafioCompartilhado = true;
      }

      const historicoSnap = await firestore
        .collection('usuarios')
        .doc(uid)
        .collection('desafios')
        .doc(desafio.id)
        .collection('historico_depositos')
        .get();

      const depositosDoDesafio = historicoSnap.docs.reduce((soma, historicoDoc) => {
        const dadosHistorico = historicoDoc.data() || {};
        if (!historicoPertenceAoUsuario(dadosHistorico, uid)) {
          return soma;
        }
        return soma + quantidadeDepositosNoHistorico(dadosHistorico);
      }, 0);

      if (depositosDoDesafio > melhorHistorico) {
        melhorHistorico = depositosDoDesafio;
      }

      if (desafioEhLocalParaResumo(desafio.data)) {
        temDesafioLocal = true;
        const totalLocal = inteiroOuNulo(desafio.data.total) ?? 0;
        if (totalLocal > melhorTotalLocal) {
          melhorTotalLocal = totalLocal;
        }
      }
    }

    if (melhorHistorico > 0) {
      depositosMarcados += melhorHistorico;
    } else if (temDesafioLocal && !temDesafioCompartilhado) {
      depositosMarcados += melhorTotalLocal;
    }
  }

  return Math.max(0, depositosMarcados);
}

async function main() {
  const args = new Set(process.argv.slice(2));
  const dryRun = args.has('--dry-run');
  const applyAll = args.has('--apply') || !dryRun;

  console.log(
    `Iniciando backfill de depositosMarcados (${dryRun ? 'dry-run' : 'apply'})...`,
  );

  const usuariosSnap = await firestore.collection('usuarios').get();
  let atualizados = 0;
  let ignorados = 0;

  for (const usuarioDoc of usuariosSnap.docs) {
    const uid = usuarioDoc.id.trim();
    if (!uid) {
      continue;
    }

    const dadosUsuario = usuarioDoc.data() || {};
    const depositosAtuais = inteiroOuNulo(dadosUsuario.depositosMarcados);
    const fonteAtual = textoLimpo(dadosUsuario.depositosMarcadosFonte).toLowerCase();

    if (fonteAtual === FONTE_CONTADOR_DIRETO && depositosAtuais != null) {
      ignorados += 1;
      continue;
    }

    const depositosCalculados = await calcularDepositosMarcadosLegado(uid);
    const nivelMedalha = nivelMedalhaParaDepositos(depositosCalculados);

    console.log(
      `[${applyAll ? 'update' : 'dry-run'}] ${uid}: ${depositosAtuais ?? 'n/a'} -> ${depositosCalculados}`,
    );

    if (applyAll) {
      await usuarioDoc.ref.set(
        {
          depositosMarcados: depositosCalculados,
          depositosMarcadosFonte: FONTE_CONTADOR_DIRETO,
          nivelMedalha,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
      atualizados += 1;
    }
  }

  console.log(
    `Backfill concluído. atualizados=${atualizados} ignorados=${ignorados} totalUsuarios=${usuariosSnap.size}`,
  );
}

main().catch((error) => {
  console.error('Falha no backfill de depositosMarcados:', error);
  process.exitCode = 1;
});