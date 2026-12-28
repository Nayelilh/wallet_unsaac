import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, it } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Timestamp,
  deleteDoc,
  doc,
  getDoc,
  setDoc,
  updateDoc,
} from 'firebase/firestore';

const PROJECT_ID = 'demo-wallet-unsaac';
let env;

const when = () => Timestamp.fromDate(new Date('2026-11-10T12:00:00Z'));

const validTx = (uid, extra = {}) => ({
  title: 'Almuerzo',
  category: 'Alimentación',
  amount: 12.5,
  type: 'expense',
  date: when(),
  createdBy: uid,
  ...extra,
});

const txRef = (db, uid, id = 'tx-1') =>
  doc(db, `users/${uid}/transactions/${id}`);

async function seed(uid, data = validTx(uid, { createdAt: when() })) {
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(txRef(context.firestore(), uid), data);
  });
}

before(async () => {
  const rules = readFileSync(
    new URL('../firestore.rules', import.meta.url),
    'utf8',
  ).replace(/^\uFEFF/, '');
  env = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
});

describe('transactions: lectura', () => {
  it('el propietario lee la suya', async () => {
    await seed('alice');
    const db = env.authenticatedContext('alice').firestore();
    await assertSucceeds(getDoc(txRef(db, 'alice')));
  });

  it('otro usuario no puede leer la ajena', async () => {
    await seed('alice');
    const db = env.authenticatedContext('bob').firestore();
    await assertFails(getDoc(txRef(db, 'alice')));
  });

  it('sin sesión no puede leer', async () => {
    await seed('alice');
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(txRef(db, 'alice')));
  });
});

describe('transactions: creación', () => {
  it('el propietario crea una transacción válida', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertSucceeds(setDoc(txRef(db, 'alice', 'nueva'), validTx('alice')));
  });

  it('otro usuario no puede escribir en la colección ajena', async () => {
    const db = env.authenticatedContext('bob').firestore();
    await assertFails(setDoc(txRef(db, 'alice', 'nueva'), validTx('bob')));
  });

  it('createdBy distinto del uid se rechaza', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(setDoc(txRef(db, 'alice', 'nueva'), validTx('bob')));
  });

  for (const amount of [-5, 0, 1000001]) {
    it(`el monto ${amount} se rechaza`, async () => {
      const db = env.authenticatedContext('alice').firestore();
      await assertFails(
        setDoc(txRef(db, 'alice', 'nueva'), validTx('alice', { amount })),
      );
    });
  }

  it('un tipo inválido se rechaza', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(
      setDoc(txRef(db, 'alice', 'nueva'), validTx('alice', { type: 'regalo' })),
    );
  });

  it('un título vacío se rechaza', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(
      setDoc(txRef(db, 'alice', 'nueva'), validTx('alice', { title: '' })),
    );
  });

  it('un campo no permitido se rechaza', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(
      setDoc(txRef(db, 'alice', 'nueva'), validTx('alice', { admin: true })),
    );
  });

  it('una fecha que no es timestamp se rechaza', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(
      setDoc(
        txRef(db, 'alice', 'nueva'),
        validTx('alice', { date: '2026-11-10' }),
      ),
    );
  });
});

describe('transactions: edición y borrado', () => {
  it('el propietario edita el título', async () => {
    await seed('alice');
    const db = env.authenticatedContext('alice').firestore();
    await assertSucceeds(updateDoc(txRef(db, 'alice'), { title: 'Cena' }));
  });

  it('no se puede cambiar createdBy al editar', async () => {
    await seed('alice');
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(updateDoc(txRef(db, 'alice'), { createdBy: 'bob' }));
  });

  it('no se puede cambiar createdAt al editar', async () => {
    await seed('alice');
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(
      updateDoc(txRef(db, 'alice'), {
        createdAt: Timestamp.fromDate(new Date('2000-01-01T00:00:00Z')),
      }),
    );
  });

  it('enviar a la papelera escribe deletedAt', async () => {
    await seed('alice');
    const db = env.authenticatedContext('alice').firestore();
    await assertSucceeds(updateDoc(txRef(db, 'alice'), { deletedAt: when() }));
  });

  it('el propietario borra la suya', async () => {
    await seed('alice');
    const db = env.authenticatedContext('alice').firestore();
    await assertSucceeds(deleteDoc(txRef(db, 'alice')));
  });

  it('otro usuario no borra la ajena', async () => {
    await seed('alice');
    const db = env.authenticatedContext('bob').firestore();
    await assertFails(deleteDoc(txRef(db, 'alice')));
  });
});

describe('users/{uid}', () => {
  it('el propietario crea su perfil', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertSucceeds(setDoc(doc(db, 'users/alice'), { displayName: 'Ana' }));
  });

  it('otro usuario no puede escribir el perfil ajeno', async () => {
    const db = env.authenticatedContext('bob').firestore();
    await assertFails(setDoc(doc(db, 'users/alice'), { displayName: 'X' }));
  });

  it('el perfil no se puede borrar', async () => {
    await env.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'users/alice'), { displayName: 'Ana' });
    });
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(deleteDoc(doc(db, 'users/alice')));
  });

  it('rechaza campos arbitrarios en el perfil', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(
      setDoc(doc(db, 'users/alice'), { campo_arbitrario: 'x'.repeat(50) }),
    );
  });
});
