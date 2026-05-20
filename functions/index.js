const admin = require('firebase-admin');
const { onDocumentUpdated } = require('firebase-functions/v2/firestore');
const { onSchedule } = require('firebase-functions/v2/scheduler');

admin.initializeApp();

const firestore = admin.firestore();
const storage = admin.storage().bucket();
const messaging = admin.messaging();

function asString(value) {
  return String(value ?? '').trim();
}

function asInt(value, fallback = 0) {
  if (typeof value === 'number' && Number.isFinite(value)) {
    return Math.trunc(value);
  }
  const parsed = parseInt(String(value ?? '').trim(), 10);
  return Number.isFinite(parsed) ? parsed : fallback;
}

function toDate(value) {
  if (!value) return null;
  if (typeof value.toDate === 'function') {
    return value.toDate();
  }
  if (value instanceof Date) return value;
  if (typeof value === 'string') {
    const parsed = new Date(value);
    return Number.isNaN(parsed.getTime()) ? null : parsed;
  }
  if (typeof value === 'number') {
    const parsed = new Date(value);
    return Number.isNaN(parsed.getTime()) ? null : parsed;
  }
  return null;
}

function toMillis(value) {
  if (!value) return null;
  if (typeof value.toMillis === 'function') return value.toMillis();
  if (value instanceof Date) return value.getTime();
  if (typeof value === 'number') return value;
  return null;
}

function hashBucket(text) {
  const normalized = asString(text);
  let hash = 0;
  for (let index = 0; index < normalized.length; index += 1) {
    hash = ((hash * 31) + normalized.charCodeAt(index)) & 0x7fffffff;
  }
  return hash % 2;
}

function localDateParts(date, offsetMinutes) {
  const shifted = new Date(date.getTime() + (offsetMinutes * 60000));
  return {
    year: shifted.getUTCFullYear(),
    month: shifted.getUTCMonth(),
    day: shifted.getUTCDate(),
    hour: shifted.getUTCHours(),
    minute: shifted.getUTCMinutes(),
  };
}

function sameLocalDay(left, right, offsetMinutes) {
  if (!left || !right) return false;
  const a = localDateParts(left, offsetMinutes);
  const b = localDateParts(right, offsetMinutes);
  return a.year === b.year && a.month === b.month && a.day === b.day;
}

function countInactiveDays(lastDepositAt, now, offsetMinutes) {
  if (!lastDepositAt) return 0;
  const current = localDateParts(now, offsetMinutes);
  const previous = localDateParts(lastDepositAt, offsetMinutes);
  const currentDate = Date.UTC(current.year, current.month, current.day);
  const previousDate = Date.UTC(previous.year, previous.month, previous.day);
  const difference = Math.floor((currentDate - previousDate) / 86400000);
  return difference < 0 ? 0 : difference;
}

function nextReminderUtc(now, preferredMinuteOfDay, ignoredCount, depositedToday, offsetMinutes) {
  const local = new Date(now.getTime() + (offsetMinutes * 60000));
  const hour = Math.floor(preferredMinuteOfDay / 60);
  const minute = preferredMinuteOfDay % 60;
  let candidateLocal = new Date(Date.UTC(
    local.getUTCFullYear(),
    local.getUTCMonth(),
    local.getUTCDate(),
    hour,
    minute,
    0,
    0,
  ));

  if (candidateLocal.getTime() <= local.getTime() + (10 * 60000) || depositedToday) {
    candidateLocal = new Date(candidateLocal.getTime() + 86400000);
  }

  const backoffDays = ignoredCount <= 0 ? 0 : Math.min(7, ignoredCount);
  if (backoffDays > 0) {
    candidateLocal = new Date(candidateLocal.getTime() + (backoffDays * 86400000));
  }

  return new Date(candidateLocal.getTime() - (offsetMinutes * 60000));
}

function suggestedDepositCentavos({
  streakDays,
  daysInactive,
  progressPercent,
  ignoredCount,
  hourOfDay,
  activeChallengeCount,
  totalDeposits,
}) {
  if (daysInactive >= 5) return 1000;
  if (streakDays >= 7) return 5000;
  if (progressPercent >= 85) return 2000;
  if (ignoredCount >= 3) return 500;
  if (activeChallengeCount > 1) return 1000;
  if (totalDeposits <= 0) return 1000;
  if (hourOfDay >= 18) return 1500;
  return 1000;
}

function buildReminderCopy({
  uid,
  streakDays,
  daysInactive,
  progressPercent,
  hourOfDay,
  ignoredCount,
  activeChallengeCount,
  totalDeposits,
}) {
  const bucket = hashBucket(uid) === 0 ? 'A' : 'B';
  const variantB = bucket === 'B';
  const inactive = daysInactive >= 3;
  const strongStreak = streakDays >= 7;
  const nearGoal = progressPercent >= 80;
  const morning = hourOfDay >= 6 && hourOfDay < 12;
  const afternoon = hourOfDay >= 12 && hourOfDay < 18;

  let title = 'Seu depósito de hoje';
  if (inactive) {
    title = 'Hora de retomar seu ritmo';
  } else if (strongStreak) {
    title = 'Sua sequência está forte';
  } else if (nearGoal) {
    title = 'Falta pouco para a meta';
  }

  let body;
  if (inactive) {
    body = variantB
      ? `Você já ficou ${daysInactive} dias sem depositar. Um passo hoje reativa a sequência.`
      : 'Seu eu do futuro agradece um novo depósito hoje. Vamos voltar ao ritmo?';
  } else if (strongStreak) {
    body = variantB
      ? `Você manteve ${streakDays} dias de consistência. Não interrompa agora.`
      : `Você já manteve sua sequência por ${streakDays} dias. Não pare agora.`;
  } else if (nearGoal) {
    body = variantB
      ? `Você está a ${Math.max(0, Math.round(100 - progressPercent))}% da meta. Falta pouco.`
      : 'Falta pouco para sua meta. Continue firme.';
  } else if (morning) {
    body = variantB
      ? 'Começar cedo ajuda a manter a disciplina. Um depósito pequeno já conta.'
      : 'Pequenos depósitos criam grandes resultados. Que tal começar o dia avançando?';
  } else if (afternoon) {
    body = variantB
      ? 'Ainda dá tempo de fechar o dia com progresso. Faça um depósito rápido agora.'
      : 'Seu progresso de hoje pode ficar ainda melhor com um depósito rápido.';
  } else {
    body = variantB
      ? 'Fechar o dia com disciplina faz diferença. Um clique resolve.'
      : 'Seu eu do futuro agradece esse depósito de hoje 💰';
  }

  if (ignoredCount >= 3) {
    body = variantB
      ? 'Vamos reduzir o ritmo e lembrar só no melhor momento.'
      : 'Queremos te lembrar sem exagerar e no melhor horário.';
  }

  if (activeChallengeCount > 1) {
    body = `${body} Selecione rapidamente o desafio certo e siga em frente.`;
  }

  return {
    title,
    body,
    variant: bucket,
    suggestedAmountCentavos: suggestedDepositCentavos({
      streakDays,
      daysInactive,
      progressPercent,
      ignoredCount,
      hourOfDay,
      activeChallengeCount,
      totalDeposits,
    }),
  };
}

function parseChallengeProgress(challengeData) {
  const listaBruta = Array.isArray(challengeData.listaDepositos)
    ? challengeData.listaDepositos
    : Array.isArray(challengeData.depositos)
      ? challengeData.depositos
      : [];
  const lista = listaBruta.map((value) => value === true);
  const total = lista.length > 0
    ? lista.filter(Boolean).length
    : asInt(challengeData.total, 0);
  const quantidade = asInt(challengeData.quantidadeDepositos, lista.length || 200);
  const progressPercent = quantidade > 0
    ? Math.round((total / quantidade) * 100)
    : 0;

  return {
    total,
    quantidade,
    progressPercent,
  };
}

async function getChallengeProgressForUser(uid, challengeId) {
  const challengeKey = asString(challengeId);
  if (!challengeKey) {
    return null;
  }

  try {
    const challengeSnap = await firestore
      .collection('usuarios')
      .doc(uid)
      .collection('desafios')
      .doc(challengeKey)
      .get();

    if (!challengeSnap.exists) return null;
    const challengeData = challengeSnap.data() || {};
    const progress = parseChallengeProgress(challengeData);
    return {
      challengeName: primeiroTextoNaoVazio(challengeData.nome, 'Desafio'),
      progressPercent: progress.progressPercent,
    };
  } catch (_) {
    return null;
  }
}

function chunkArray(values, size) {
  const result = [];
  for (let index = 0; index < values.length; index += size) {
    result.push(values.slice(index, index + size));
  }
  return result;
}

async function enqueueReminderNotification({
  userRef,
  uid,
  title,
  body,
  payload,
  tokens,
}) {
  const notificationDoc = userRef.collection('notificacoes').doc();
  await notificationDoc.set({
    titulo: title,
    mensagem: body,
    tipo: 'deposito_programado',
    lida: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    payload,
  }, { merge: true });

  const chunks = chunkArray(tokens, 500);
  const deliveryResults = [];
  for (const tokenChunk of chunks) {
    const response = await messaging.sendEachForMulticast({
      tokens: tokenChunk,
      notification: {
        title,
        body,
      },
      data: Object.entries(payload).reduce((accumulator, [key, value]) => {
        accumulator[key] = String(value ?? '');
        return accumulator;
      }, {}),
      android: {
        priority: 'high',
      },
      apns: {
        payload: {
          aps: {
            sound: 'default',
          },
        },
      },
    });
    deliveryResults.push({ tokenChunk, response });
  }

  return deliveryResults;
}

function normalizarParteIdDocumento(value) {
  return String(value ?? '').trim().replace(/[^A-Za-z0-9_-]/g, '_');
}

function primeiroTextoNaoVazio(...valores) {
  for (const valor of valores) {
    const texto = String(valor ?? '').trim();
    if (texto.length > 0) {
      return texto;
    }
  }
  return '';
}

function idNotificacaoSolicitacaoAprovada(codigoCompartilhado, participanteUid) {
  return `solicitacao_aprovada_${normalizarParteIdDocumento(codigoCompartilhado)}_${normalizarParteIdDocumento(participanteUid)}`;
}

function toMillis(value) {
  if (!value) return null;
  if (typeof value.toMillis === 'function') return value.toMillis();
  if (value instanceof Date) return value.getTime();
  if (typeof value === 'number') return value;
  return null;
}

async function recursiveDeleteIfPossible(reference) {
  try {
    await firestore.recursiveDelete(reference);
  } catch (error) {
    console.warn(`Recursive delete failed for ${reference.path}:`, error);
    try {
      await reference.delete();
    } catch (deleteError) {
      console.warn(`Document delete failed for ${reference.path}:`, deleteError);
    }
  }
}

async function deleteSharedChallengesForUid(uid) {
  const references = new Map();

  for (const fieldName of ['ownerUid', 'desafioOrigemUid']) {
    const snapshot = await firestore
      .collection('desafios_compartilhados')
      .where(fieldName, '==', uid)
      .get();

    for (const doc of snapshot.docs) {
      references.set(doc.id, doc.ref);
    }
  }

  for (const reference of references.values()) {
    await recursiveDeleteIfPossible(reference);
  }
}

async function deleteSharedChallengeParticipationsForUid(uid) {
  const references = new Map();

  for (const fieldName of ['uid', 'participanteUid']) {
    const snapshot = await firestore
      .collectionGroup('participantes')
      .where(fieldName, '==', uid)
      .get();

    for (const doc of snapshot.docs) {
      references.set(doc.ref.path, doc.ref);
    }
  }

  for (const reference of references.values()) {
    await recursiveDeleteIfPossible(reference);
  }
}

async function cleanupExpiredTempLogin(sessionDoc) {
  const sessionData = sessionDoc.data() || {};
  const uid = typeof sessionData.uid === 'string' && sessionData.uid.trim().length > 0
    ? sessionData.uid.trim()
    : sessionDoc.id;
  const deviceSessionId = typeof sessionData.deviceSessionId === 'string'
    && sessionData.deviceSessionId.trim().length > 0
    ? sessionData.deviceSessionId.trim()
    : null;

  if (!uid) {
    await sessionDoc.ref.delete().catch(() => {});
    return;
  }

  const userRef = firestore.collection('usuarios').doc(uid);
  const photoRef = storage.file(`perfil_fotos/${uid}.jpg`);

  await deleteSharedChallengesForUid(uid);
  await deleteSharedChallengeParticipationsForUid(uid);
  await recursiveDeleteIfPossible(userRef);

  if (deviceSessionId) {
    await recursiveDeleteIfPossible(
      firestore.collection('anon_device_sessions').doc(deviceSessionId)
    );
  }

  try {
    await admin.auth().deleteUser(uid);
  } catch (error) {
    if (error?.code !== 'auth/user-not-found') {
      console.warn(`Auth delete failed for ${uid}:`, error);
    }
  }

  try {
    await photoRef.delete({ ignoreNotFound: true });
  } catch (error) {
    console.warn(`Storage delete failed for ${uid}:`, error);
  }

  try {
    await sessionDoc.ref.delete();
  } catch (error) {
    console.warn(`Session delete failed for ${sessionDoc.ref.path}:`, error);
  }
}

exports.cleanupExpiredTempLogins = onSchedule(
  {
    schedule: 'every 5 minutes',
    timeZone: 'America/Sao_Paulo',
    region: 'southamerica-east1',
  },
  async () => {
    const cutoff = admin.firestore.Timestamp.now();
    const snapshot = await firestore
      .collection('temp_login_sessions')
      .where('expiresAt', '<=', cutoff)
      .get();

    if (snapshot.empty) {
      return;
    }

    for (const sessionDoc of snapshot.docs) {
      const data = sessionDoc.data() || {};
      if ((data.status ?? 'active') !== 'active') {
        continue;
      }

      const expiresAtMillis = toMillis(data.expiresAt);
      if (expiresAtMillis == null || expiresAtMillis > Date.now()) {
        continue;
      }

      await cleanupExpiredTempLogin(sessionDoc);
    }
  }
);

exports.notificarAprovacaoSolicitacaoCompartilhada = onDocumentUpdated(
  {
    document: 'desafios_compartilhados/{codigoCompartilhado}/participantes/{participanteDocId}',
    region: 'southamerica-east1',
  },
  async (event) => {
    const beforeData = event.data.before.data() || {};
    const afterData = event.data.after.data() || {};

async function processarLembreteDepositoUsuario(userDoc) {
  const data = userDoc.data() || {};
  const uid = userDoc.id;
  const now = new Date();
  const timezoneOffsetMinutes = asInt(data.notificationTimezoneOffsetMinutes, 0);
  const preferredMinuteOfDay = asInt(data.notificationPreferredMinuteOfDay, 9 * 60);
  const lastDepositAt = toDate(data.notificationLastDepositAt)
    || toDate(data.ultimoDeposito)
    || toDate(data.lastDepositAt);
  const lastOpenedAt = toDate(data.notificationLastOpenedAt);
  const lastReminderAt = toDate(data.notificationLastReminderAt);
  const storedIgnoredCount = asInt(data.notificationIgnoredCount, 0);
  const tokens = Array.isArray(data.notificationTokens)
    ? data.notificationTokens
        .map((token) => asString(token))
        .filter((token) => token.length > 0)
    : [];

  if (tokens.length === 0) return;

  const openedAfterReminder =
    lastReminderAt && lastOpenedAt && lastOpenedAt.getTime() > lastReminderAt.getTime();
  const depositedAfterReminder =
    lastReminderAt && lastDepositAt && lastDepositAt.getTime() > lastReminderAt.getTime();
  const effectiveIgnoredCount =
    lastReminderAt && !openedAfterReminder && !depositedAfterReminder
      ? storedIgnoredCount + 1
      : 0;

  if (lastDepositAt && sameLocalDay(lastDepositAt, now, timezoneOffsetMinutes)) {
    const nextSendAt = nextReminderUtc(
      now,
      preferredMinuteOfDay,
      effectiveIgnoredCount,
      true,
      timezoneOffsetMinutes,
    );

    await userDoc.ref.set({
      'notificationIgnoredCount': effectiveIgnoredCount,
      'notificationNextSendAt': admin.firestore.Timestamp.fromDate(nextSendAt),
      'updatedAt': admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });
    return;
  }

  let nextSendAt = toDate(data.notificationNextSendAt);
  if (!nextSendAt) {
    nextSendAt = nextReminderUtc(
      now,
      preferredMinuteOfDay,
      effectiveIgnoredCount,
      false,
      timezoneOffsetMinutes,
    );
    await userDoc.ref.set({
      'notificationIgnoredCount': effectiveIgnoredCount,
      'notificationNextSendAt': admin.firestore.Timestamp.fromDate(nextSendAt),
      'updatedAt': admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });
    return;
  }

  if (nextSendAt.getTime() > now.getTime()) {
    if (effectiveIgnoredCount !== storedIgnoredCount) {
      await userDoc.ref.set({
        'notificationIgnoredCount': effectiveIgnoredCount,
        'updatedAt': admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });
    }
    return;
  }

  const lastChallengeId = asString(data.notificationLastChallengeId);
  let challengeName = asString(data.notificationLastChallengeName) || 'Desafio';
  let progressPercent = Math.min(100, Math.round(asInt(data.depositosMarcados, 0) / 2));

  if (lastChallengeId) {
    const challengeProgress = await getChallengeProgressForUser(uid, lastChallengeId);
    if (challengeProgress) {
      challengeName = challengeProgress.challengeName || challengeName;
      progressPercent = challengeProgress.progressPercent;
    }
  }

  const localNow = new Date(now.getTime() + (timezoneOffsetMinutes * 60000));
  const copy = buildReminderCopy({
    uid,
    streakDays: asInt(data.notificationStreakDays, 0),
    daysInactive: countInactiveDays(lastDepositAt, now, timezoneOffsetMinutes),
    progressPercent,
    hourOfDay: localNow.getUTCHours(),
    ignoredCount: effectiveIgnoredCount,
    activeChallengeCount: 1,
    totalDeposits: asInt(data.notificationTotalDeposits, asInt(data.depositosMarcados, 0)),
  });

  const payload = {
    kind: 'deposit_reminder',
    origin: 'fcm',
    actionId: 'deposit_action',
    challengeId: lastChallengeId,
    challengeName,
    challengeCount: 1,
    suggestedAmountCentavos: copy.suggestedAmountCentavos,
    shouldOpenChallengeChooser: true,
    campaignId: 'daily_reminder',
    variant: copy.variant,
  };

  let invalidTokens = [];
  try {
    const deliveryResults = await enqueueReminderNotification({
      userRef: userDoc.ref,
      uid,
      title: copy.title,
      body: copy.body,
      payload,
      tokens,
    });

    for (const { tokenChunk, response } of deliveryResults) {
      response.responses.forEach((item, index) => {
        if (item.success) return;
        const code = String(item.error?.code ?? item.error?.message ?? '').toLowerCase();
        if (code.includes('registration-token-not-registered') ||
            code.includes('invalid-registration-token') ||
            code.includes('registration token not registered') ||
            code.includes('invalid registration token')) {
          invalidTokens.push(tokenChunk[index]);
        }
      });
    }
  } catch (error) {
    console.warn(`Falha ao enviar lembrete para ${uid}:`, error);
    return;
  }

  if (invalidTokens.length > 0) {
    await userDoc.ref.set({
      'notificationTokens': admin.firestore.FieldValue.arrayRemove(...invalidTokens),
      'updatedAt': admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });
  }

  const nextReminderAt = nextReminderUtc(
    now,
    preferredMinuteOfDay,
    effectiveIgnoredCount,
    false,
    timezoneOffsetMinutes,
  );

  await userDoc.ref.set({
    'notificationLastReminderAt': admin.firestore.FieldValue.serverTimestamp(),
    'notificationNextSendAt': admin.firestore.Timestamp.fromDate(nextReminderAt),
    'notificationIgnoredCount': effectiveIgnoredCount,
    'notificationLastVariant': copy.variant,
    'notificationLastChallengeId': lastChallengeId,
    'notificationLastChallengeName': challengeName,
    'notificationLastReminderCopyTitle': copy.title,
    'notificationLastReminderCopyBody': copy.body,
    'updatedAt': admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });
}

exports.sendDepositReminderCampaigns = onSchedule(
  {
    schedule: 'every 15 minutes',
    timeZone: 'America/Sao_Paulo',
    region: 'southamerica-east1',
  },
  async () => {
    const snapshot = await firestore
      .collection('usuarios')
      .where('notificationEnabled', '==', true)
      .get();

    if (snapshot.empty) {
      return;
    }

    for (const userDoc of snapshot.docs) {
      try {
        await processarLembreteDepositoUsuario(userDoc);
      } catch (error) {
        console.warn(`Falha ao processar lembrete para ${userDoc.id}:`, error);
      }
    }
  }
);
    const beforeStatus = String(beforeData.status ?? '').trim().toLowerCase();
    const afterStatus = String(afterData.status ?? '').trim().toLowerCase();

    if (beforeStatus !== 'pending' || afterStatus !== 'accepted') {
      return;
    }

    const codigoCompartilhado = String(
      event.params.codigoCompartilhado ?? ''
    ).trim();
    const targetUid = primeiroTextoNaoVazio(
      afterData.uid,
      afterData.participanteUid,
      event.params.participanteDocId,
    );

    if (!codigoCompartilhado || !targetUid) {
      return;
    }

    const challengeSnap = await firestore
      .collection('desafios_compartilhados')
      .doc(codigoCompartilhado)
      .get();

    if (!challengeSnap.exists) {
      return;
    }

    const challengeData = challengeSnap.data() || {};
    const nomeBase = primeiroTextoNaoVazio(
      challengeData.nome,
      'Desafio compartilhado',
    );
    const nomeDesafio = nomeBase.endsWith(' (Compartilhado)')
      ? nomeBase
      : `${nomeBase} (Compartilhado)`;
    const participanteNome = primeiroTextoNaoVazio(
      afterData.nome,
      'Participante',
    );
    const notificationId = idNotificacaoSolicitacaoAprovada(
      codigoCompartilhado,
      targetUid,
    );

    await firestore
      .collection('usuarios')
      .doc(targetUid)
      .collection('notificacoes')
      .doc(notificationId)
      .set(
        {
          'titulo': 'Solicitação aprovada',
          'mensagem':
              `Sua entrada no desafio "${nomeDesafio}" foi aprovada pelo criador.`,
          'tipo': 'solicitacao_aprovada',
          'createdAt': admin.firestore.FieldValue.serverTimestamp(),
          'lida': false,
          'codigoCompartilhado': codigoCompartilhado,
          'participanteUid': targetUid,
          'participanteNome': participanteNome,
        },
        { merge: true },
      );
  }
);