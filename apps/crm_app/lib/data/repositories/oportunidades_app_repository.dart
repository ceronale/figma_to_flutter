import 'package:crm_api/crm_api.dart';
import 'package:ui/ui.dart';

import '../mappers/seguimiento_mapper.dart';

/// App repository: gestiones API ↔ UI [Opportunity].
class OportunidadesAppRepository {
  OportunidadesAppRepository({required this.container});

  final CrmApiContainer container;

  ApiConfig get config => container.config;

  /// Negocios activos: Por Contactar / En Proceso (idStatus 4 → Por Contactar).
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

  /// Negocios logrados (idStatus 3).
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

    final byId = <String, ClienteResumenDto>{};
    clientes.when(
      ok: (items) {
        for (final c in items) {
          final id = c.idClte;
          if (id != null && id.isNotEmpty) byId[id] = c;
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
    if (byId.isEmpty) return rows;

    final out = <Opportunity>[];
    for (final o in rows) {
      final c = byId[o.clientId];
      if (c == null) {
        out.add(o);
        continue;
      }
      final cod = c.codGrupo ?? '';
      final groupLabel =
          grupoNom[cod] ?? (cod.isEmpty ? o.economicGroup : cod);
      out.add(
        o.copyWith(
          clientName: (c.nomClte != null && c.nomClte!.trim().isNotEmpty)
              ? c.nomClte!
              : o.clientName,
          economicGroup: groupLabel,
          sector: (c.descripCodSeg != null && c.descripCodSeg!.trim().isNotEmpty)
              ? c.descripCodSeg!
              : o.sector,
        ),
      );
    }
    return out;
  }

  Future<Result<RegistroProspectoResult>> addProspecto(
    RegistroProspectoRequest request,
  ) {
    return container.oportunidadesRepository.addProspecto(request);
  }

  /// Valida cliente al añadir prospecto (`GET /clientes?idClte=`).
  Future<Result<ClienteResumenDto?>> findCliente(String idClte) {
    return container.clienteRepository
        .findByIdClte(normalizeIdClteForApi(idClte));
  }

  /// Persiste edición de gestión (`PATCH /formularios-accion-comercial/{idReg}`).
  Future<Result<Opportunity>> updateGestion(Opportunity updated) async {
    if (updated.idReg == null) {
      return const Err(
        BusinessFailure(
          'No se puede guardar: la gestión no tiene idReg de la API',
          code: 422,
        ),
      );
    }
    final request = patchFromOpportunity(updated);
    final patch = await container.formularioRepository.patch(
      updated.idReg!,
      request,
    );
    return patch.when(
      ok: (dto) {
        final status = statusFromApi(
          idStatus: dto.idStatus ?? request.idStatus,
        );
        return Ok(
          updated.copyWith(
            status: status,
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

  Future<Result<bool>> updateGestionesBulk(List<Opportunity> rows) async {
    for (final o in rows) {
      if (o.idReg == null) {
        return const Err(
          BusinessFailure(
            'No se puede guardar masivo: hay gestiones sin idReg de la API',
            code: 422,
          ),
        );
      }
      final r = await updateGestion(o);
      if (r.isError) return Err(r.errorOrNull!);
    }
    return const Ok(true);
  }

  /// Satélites para drawer: posiciones + contactos (sin GET /clientes/{id}).
  Future<Result<Opportunity>> enrichClientDetail(Opportunity base) async {
    if (base.clientId.trim().isEmpty) {
      return Ok(base);
    }
    final id = base.clientId;
    final pos = await container.clienteRepository.listAllPosiciones(idClte: id);
    final contacts =
        await container.clienteRepository.listAllContactos(idClte: id);
    final products =
        await container.clienteRepository.listAllProductos(idClte: id);

    final bank = <ClientBankProduct>[];
    pos.when(
      ok: (items) {
        for (final p in items) {
          final bs = (p.saldoBs ?? '').trim();
          final usd = (p.saldoUsd ?? '').trim();
          final hasUsd = usd.isNotEmpty && usd != '0' && usd != '0.0';
          bank.add(
            ClientBankProduct(
              name: p.balance ?? p.codTipoProduc ?? 'Cuenta',
              accountNumber: p.codTipoProduc ?? id,
              currency: hasUsd ? 'USD' : 'VES',
              balance: hasUsd ? usd : bs,
              saldoBs: bs,
              saldoUsd: usd,
              updatedAt: _formatPosicionDate(p.fchUltActualiz),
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
            bank.add(
              ClientBankProduct(
                name: p.nomProduc ?? p.categProduc ?? 'Producto',
                accountNumber: p.codTipoProduc ?? id,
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
    contacts.when(
      ok: (items) {
        if (items.isEmpty) return;
        final c = items.first;
        enriched = enriched.copyWith(
          companyContact: _preferText(c.nomRelac, enriched.companyContact),
          // tipoContacto del satélite ≈ canal; categContacto = categoría CRM.
          contactType: _preferText(c.tipoContacto, enriched.contactType),
          contactCategory: _preferText(c.categContacto, enriched.contactCategory),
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

String _formatPosicionDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '';
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(raw.trim());
  if (m != null) return '${m[3]}/${m[2]}/${m[1]}';
  return raw.trim();
}
