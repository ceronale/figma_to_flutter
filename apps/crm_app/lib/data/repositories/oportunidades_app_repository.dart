import 'package:crm_api/crm_api.dart';
import 'package:ui/ui.dart';

import '../data_defaults.dart';
import '../mappers/seguimiento_mapper.dart';

/// Contrato de datos de gestiones/oportunidades (lo que ve el ViewModel).
///
/// La implementación real habla con la API; los tests usan una falsa.
abstract interface class OportunidadesDataSource {
  /// Negocios activos: pipeline abierto (ver StatusRules).
  Future<Result<List<Opportunity>>> listActivos();

  /// Negocios logrados (ver StatusRules).
  Future<Result<List<Opportunity>>> listLogrados();

  Future<Result<RegistroProspectoResult>> addProspecto(
    RegistroProspectoRequest request,
  );

  /// Valida cliente al añadir prospecto (GET /clientes?idClte=).
  Future<Result<ClienteResumenDto?>> findCliente(String idClte);

  /// Persiste edición de gestión (PATCH /formularios-accion-comercial/{idReg}).
  Future<Result<Opportunity>> updateGestion(
    Opportunity updated, {
    Opportunity? before,
  });

  Future<Result<bool>> updateGestionesBulk(
    List<Opportunity> rows, {
    List<Opportunity>? beforeRows,
  });

  /// Satélites para drawer Información / Posición: contactos + posiciones.
  Future<Result<Opportunity>> enrichClientDetail(Opportunity base);
}

/// App repository: gestiones API <-> UI [Opportunity].
class OportunidadesAppRepository implements OportunidadesDataSource {
  OportunidadesAppRepository({required this.container});

  final CrmApiContainer container;

  @override
  Future<Result<List<Opportunity>>> listActivos() async {
    final all = await _listAll();
    return all.when(
      ok: (rows) => Ok([
        for (final o in rows)
          if (o.status.isActive) o,
      ]),
      err: Err.new,
    );
  }

  @override
  Future<Result<List<Opportunity>>> listLogrados() async {
    final all = await _listAll();
    return all.when(
      ok: (rows) => Ok([
        for (final o in rows)
          if (o.status.isWon) o,
      ]),
      err: Err.new,
    );
  }

  Future<Result<List<Opportunity>>> _listAll() async {
    // gestiones (no seguimiento): RN-051 de seguimiento excluye MASIVA y
    // desincroniza Resumen / activos / logrados.
    final remote = await container.oportunidadesRepository.listAllGestiones();
    if (remote.isError) return Err(remote.errorOrNull!);

    final rows = [
      for (final dto in remote.valueOrNull!) opportunityFromSeguimiento(dto),
    ];

    final enriched = await _enrichWithClientes(rows);
    return Ok(enriched);
  }

  Future<List<Opportunity>> _enrichWithClientes(List<Opportunity> rows) async {
    final clientes = await container.clienteRepository.listAllClientes();
    final grupos = await container.catalogRepository.getGruposEconomicos();
    final tipos = await container.catalogRepository.getTiposContacto();

    final byId = <String, ClienteResumenDto>{};
    clientes.when(
      ok: (items) {
        for (final c in items) {
          final id = c.idClte;
          if (id != null && id.isNotEmpty) {
            byId[id] = c;
            byId[normalizeIdClteForApi(id)] = c;
          }
        }
      },
      err: (_) {},
    );
    final grupoNom = <String, String>{};
    grupos.when(
      ok: (items) {
        for (final g in items) {
          if (g.id.isNotEmpty) grupoNom[g.id] = g.label;
        }
      },
      err: (_) {},
    );
    final tipoNom = <int, String>{};
    tipos.when(
      ok: (items) {
        for (final t in items) {
          final id = int.tryParse(t.id);
          if (id != null && t.label.trim().isNotEmpty) {
            tipoNom[id] = t.label.trim();
          }
        }
      },
      err: (_) {},
    );

    final out = <Opportunity>[];
    for (final o in rows) {
      final c = byId[o.clientId] ?? byId[normalizeIdClteForApi(o.clientId)];
      final cod = c?.codGrupo ?? '';
      final groupFromCliente = cod.isEmpty ? '' : (grupoNom[cod] ?? cod);
      final contactType = o.contactType.trim().isNotEmpty
          ? o.contactType
          : (o.idTipoContacto != null
              ? (tipoNom[o.idTipoContacto!] ?? '')
              : '');

      if (c == null && contactType == o.contactType) {
        out.add(o);
        continue;
      }

      out.add(
        o.copyWith(
          clientName: (c?.nomClte != null && c!.nomClte!.trim().isNotEmpty)
              ? c.nomClte!
              : o.clientName,
          economicGroup: o.economicGroup.trim().isNotEmpty
              ? o.economicGroup
              : (groupFromCliente.isNotEmpty
                  ? groupFromCliente
                  : o.economicGroup),
          sector: o.sector.trim().isNotEmpty
              ? o.sector
              : ((c?.descripCodSeg != null &&
                      c!.descripCodSeg!.trim().isNotEmpty)
                  ? c.descripCodSeg!
                  : o.sector),
          contactType: contactType,
        ),
      );
    }
    return out;
  }

  @override
  Future<Result<RegistroProspectoResult>> addProspecto(
    RegistroProspectoRequest request,
  ) {
    return container.oportunidadesRepository.addProspecto(request);
  }

  @override
  Future<Result<ClienteResumenDto?>> findCliente(String idClte) {
    return container.clienteRepository
        .findByIdClte(normalizeIdClteForApi(idClte));
  }

  @override
  Future<Result<Opportunity>> updateGestion(
    Opportunity updated, {
    Opportunity? before,
  }) async {
    if (updated.idReg == null) {
      return const Err(
        BusinessFailure(
          'No se puede guardar: la gestión no tiene idReg de la API',
          code: 422,
        ),
      );
    }
    final request = patchFromOpportunity(updated, before: before);
    final patch = await container.formularioRepository.patch(
      updated.idReg!,
      request,
    );
    return patch.when(
      ok: (dto) {
        return Ok(
          updated.copyWith(
            companyContact: dto.nomContacto ?? updated.companyContact,
            comments: dto.coment ?? updated.comments,
            amountAchieved: dto.mtoOport ?? updated.amountAchieved,
            idStatus: dto.idStatus ?? request.idStatus,
            idStatusEsp: dto.idStatusEsp ?? request.idStatusEsp,
          ),
        );
      },
      err: Err.new,
    );
  }

  @override
  Future<Result<bool>> updateGestionesBulk(
    List<Opportunity> rows, {
    List<Opportunity>? beforeRows,
  }) async {
    final beforeByReg = <int, Opportunity>{
      for (final b in beforeRows ?? const <Opportunity>[])
        if (b.idReg != null) b.idReg!: b,
    };
    for (final o in rows) {
      if (o.idReg == null) {
        return const Err(
          BusinessFailure(
            'No se puede guardar masivo: hay gestiones sin idReg de la API',
            code: 422,
          ),
        );
      }
      final r = await updateGestion(
        o,
        before: beforeByReg[o.idReg!],
      );
      if (r.isError) return Err(r.errorOrNull!);
    }
    return const Ok(true);
  }

  @override
  Future<Result<Opportunity>> enrichClientDetail(Opportunity base) async {
    if (base.clientId.trim().isEmpty) {
      return Ok(base);
    }
    final id = normalizeIdClteForApi(base.clientId);
    final pos = await container.clienteRepository.listAllPosiciones(idClte: id);
    final contacts =
        await container.clienteRepository.listAllContactos(idClte: id);
    final products =
        await container.clienteRepository.listAllProductos(idClte: id);
    final cliente = await container.clienteRepository.findByIdClte(id);
    final tipos = await container.catalogRepository.getTiposContacto();
    final grupos = await container.catalogRepository.getGruposEconomicos();

    // nombres legibles desde cliente-productos (posiciones solo trae CTA/CRED).
    final productNames = <String, String>{};
    products.when(
      ok: (items) {
        for (final p in items) {
          final cod = (p.codTipoProduc ?? '').trim();
          final nom = (p.nomProduc ?? '').trim();
          if (cod.isNotEmpty && nom.isNotEmpty) productNames[cod] = nom;
        }
      },
      err: (_) {},
    );

    final bank = <ClientBankProduct>[];
    pos.when(
      ok: (items) {
        for (final p in items) {
          final bs = (p.saldoBs ?? '').trim();
          final usd = (p.saldoUsd ?? '').trim();
          final hasUsd =
              usd.isNotEmpty && (AppInput.parseAmount(usd) ?? 0) != 0;
          final cod = (p.codTipoProduc ?? '').trim();
          final title = productNames[cod] ?? _posicionProductLabel(cod);
          bank.add(
            ClientBankProduct(
              name: title,
              // Sin nro de cuenta en API: no repetir el código como subtítulo.
              accountNumber: '',
              currency: hasUsd ? 'USD' : 'VES',
              balance: hasUsd ? usd : bs,
              saldoBs: bs,
              saldoUsd: usd,
              updatedAt: _formatPosicionDate(p.fchUltActualiz),
              status: (p.balance ?? '').trim().isEmpty
                  ? 'Activa'
                  : p.balance!.trim(),
            ),
          );
        }
      },
      err: (_) {},
    );
    if (bank.isEmpty) {
      products.when(
        ok: (items) {
          for (final p in items) {
            final lim = p.mtoLimCdtoUsado ?? p.mtoLimCdtoOtorg ?? '';
            final cod = (p.codTipoProduc ?? '').trim();
            final title =
                (p.nomProduc ?? p.categProduc ?? _posicionProductLabel(cod))
                    .trim();
            bank.add(
              ClientBankProduct(
                name: title.isEmpty ? DataDefaults.productoLabel : title,
                accountNumber: '',
                currency: 'VES',
                balance: lim,
                saldoBs: lim,
              ),
            );
          }
        },
        err: (_) {},
      );
    }

    var enriched = base.copyWith(bankProducts: bank);

    // Tipo de contacto de la GESTIÓN (dim), no el canal del satélite contactos.
    if (enriched.contactType.trim().isEmpty &&
        enriched.idTipoContacto != null) {
      tipos.when(
        ok: (items) {
          for (final t in items) {
            if (t.id == '${enriched.idTipoContacto}' &&
                t.label.trim().isNotEmpty) {
              enriched = enriched.copyWith(contactType: t.label.trim());
              break;
            }
          }
        },
        err: (_) {},
      );
    }

    cliente.when(
      ok: (c) {
        if (c == null) return;
        final cod = (c.codGrupo ?? '').trim();
        var groupLabel = '';
        if (cod.isNotEmpty) {
          grupos.when(
            ok: (items) {
              for (final g in items) {
                if (g.id == cod) {
                  groupLabel = g.label;
                  break;
                }
              }
            },
            err: (_) {},
          );
          if (groupLabel.isEmpty) groupLabel = cod;
        }
        enriched = enriched.copyWith(
          clientName: _preferText(c.nomClte, enriched.clientName),
          sector: enriched.sector.trim().isNotEmpty
              ? enriched.sector
              : _preferText(c.descripCodSeg, enriched.sector),
          economicGroup: enriched.economicGroup.trim().isNotEmpty
              ? enriched.economicGroup
              : _preferText(groupLabel, enriched.economicGroup),
        );
      },
      err: (_) {},
    );

    contacts.when(
      ok: (items) {
        if (items.isEmpty) return;
        final wanted = enriched.companyContact.trim().toLowerCase();
        ClienteContactoDto c = items.first;
        if (wanted.isNotEmpty) {
          for (final item in items) {
            final nom = (item.nomRelac ?? '').trim().toLowerCase();
            if (nom == wanted) {
              c = item;
              break;
            }
          }
        }
        enriched = enriched.copyWith(
          companyContact: _preferText(c.nomRelac, enriched.companyContact),
          // No pisar tipo de gestión con tipoContacto del satélite (canal).
          contactCategory:
              _preferText(c.categContacto, enriched.contactCategory),
          categoryDetail:
              _preferText(c.categContactoDet, enriched.categoryDetail),
          relationshipType: _preferText(c.tipoRel, enriched.relationshipType),
        );
      },
      err: (_) {},
    );
    return Ok(enriched);
  }
}

String _preferText(String? primary, String fallback) {
  final p = (primary ?? '').trim();
  if (p.isNotEmpty) return p;
  return fallback;
}

/// Nombre del producto: el de la API (`cliente-productos.nomProduc`); si no
/// viene, el código tal cual (sin tabla local de nombres).
String _posicionProductLabel(String codTipoProduc) {
  final cod = codTipoProduc.trim();
  return cod.isEmpty ? DataDefaults.productoLabel : cod;
}

String _formatPosicionDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '';
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(raw.trim());
  if (m != null) return '${m[3]}/${m[2]}/${m[1]}';
  return raw.trim();
}
