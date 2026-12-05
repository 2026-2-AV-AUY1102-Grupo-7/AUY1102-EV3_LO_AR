/**
 * DEMO TEMPORAL - NO FORMA PARTE DE LA SUITE DEFINITIVA.
 *
 * Esta prueba falla a proposito para evidenciar que, cuando fallan las pruebas
 * unitarias dentro del contenedor, el job `Quality gate` informa "Fallo de build
 * o pruebas" y no un problema de seguridad o calidad (observacion de la docente).
 *
 * Se elimina inmediatamente despues de capturar la evidencia.
 */
import FirstName from './value-object/primitives/StringValueObject/__mocks__/FirstName';

describe('DEMO: fallo intencional de prueba unitaria', () => {
  it('falla a proposito para evidenciar el mensaje del quality gate', () => {
    const firstName = new FirstName('valor-real');

    expect(firstName.toString()).toBe('valor-esperado-distinto');
  });
});
