import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:ui/ui.dart';
import 'package:widgetbook/widgetbook.dart';

/// Ejemplos solo para Widgetbook (en la app vienen de `GET /dim-status`).
const _sampleStatuses = [
  OpportunityStatus(id: 1, label: 'Estatus 1'),
  OpportunityStatus(id: 2, label: 'Estatus 2'),
  OpportunityStatus(id: 3, label: 'Estatus 3'),
  OpportunityStatus(id: 4, label: 'Análisis'),
  OpportunityStatus(id: 5, label: 'Estatus 5'),
];

void main() {
  runApp(const CrmWidgetbook());
}

Widget _themed(Widget child) => Theme(data: AppTheme.light(), child: child);

class CrmWidgetbook extends StatelessWidget {
  const CrmWidgetbook({super.key});

  @override
  Widget build(BuildContext context) {
    return Widgetbook.material(
      directories: [
        WidgetbookFolder(
          name: 'CRM',
          children: [
            WidgetbookComponent(
              name: 'CrmHeader',
              useCases: [
                WidgetbookUseCase(
                  name: 'default',
                  builder: (context) => _themed(const CrmHeader()),
                ),
              ],
            ),
            WidgetbookComponent(
              name: 'StatusChip',
              useCases: [
                for (final s in _sampleStatuses)
                  WidgetbookUseCase(
                    name: s.label,
                    builder: (context) => _themed(
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: StatusChip(status: s),
                      ),
                    ),
                  ),
              ],
            ),
            WidgetbookFolder(
              name: 'Buttons',
              children: [
                WidgetbookComponent(
                  name: 'AppPrimaryButton',
                  useCases: [
                    WidgetbookUseCase(
                      name: 'default',
                      builder: (context) => _themed(
                        Center(
                          child: AppPrimaryButton(
                            label: 'Añadir Prospecto',
                            icon: Icons.person_add_alt_1,
                            onPressed: () {},
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                WidgetbookComponent(
                  name: 'AppSecondaryButton',
                  useCases: [
                    WidgetbookUseCase(
                      name: 'cancel',
                      builder: (context) => _themed(
                        Center(
                          child: AppSecondaryButton(
                            label: 'Cancelar',
                            onPressed: () {},
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                WidgetbookComponent(
                  name: 'AppTextButton',
                  useCases: [
                    WidgetbookUseCase(
                      name: 'quiet',
                      builder: (context) => _themed(
                        Center(
                          child: AppTextButton(
                            label: 'Borrar',
                            icon: Icons.auto_fix_off,
                            onPressed: () {},
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                WidgetbookComponent(
                  name: 'AppCloseButton',
                  useCases: [
                    WidgetbookUseCase(
                      name: 'default',
                      builder: (context) =>
                          _themed(Center(child: AppCloseButton(onPressed: () {}))),
                    ),
                  ],
                ),
                WidgetbookComponent(
                  name: 'AppIconAction',
                  useCases: [
                    WidgetbookUseCase(
                      name: 'row',
                      builder: (context) => _themed(
                        Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppIconAction(
                                tooltip: 'Editar gestión',
                                icon: Icons.edit_outlined,
                                onPressed: () {},
                              ),
                              AppIconAction(
                                tooltip: 'Ver detalle',
                                icon: Icons.search,
                                color: AppColors.primary,
                                onPressed: () {},
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                WidgetbookComponent(
                  name: 'Overlay footer',
                  useCases: [
                    WidgetbookUseCase(
                      name: 'cancel + primary',
                      builder: (context) => _themed(
                        Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppSecondaryButton(
                                label: 'Cancelar',
                                onPressed: () {},
                              ),
                              const SizedBox(width: 12),
                              AppPrimaryButton(
                                label: 'Guardar',
                                icon: Icons.save_outlined,
                                onPressed: () {},
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            WidgetbookComponent(
              name: 'AppSectionTabs',
              useCases: [
                WidgetbookUseCase(
                  name: 'two tabs',
                  builder: (context) => _themed(
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: AppSectionTabs(
                        labels: ['Esta gestión', 'Gestión masiva'],
                        selectedIndex: 0,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            WidgetbookComponent(
              name: 'CrmEmptyState',
              useCases: [
                WidgetbookUseCase(
                  name: 'empty',
                  builder: (context) => _themed(
                    const CrmEmptyState(
                      title: 'Sin oportunidades',
                      subtitle: 'Ajusta filtros o la búsqueda.',
                    ),
                  ),
                ),
              ],
            ),
            WidgetbookComponent(
              name: 'CrmErrorState',
              useCases: [
                WidgetbookUseCase(
                  name: 'with retry',
                  builder: (context) => _themed(
                    CrmErrorState(onRetry: () {}),
                  ),
                ),
              ],
            ),
            WidgetbookComponent(
              name: 'FiltersPanel',
              useCases: [
                WidgetbookUseCase(
                  name: 'filtersExpanded',
                  builder: (context) => _themed(
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: FiltersPanel(
                        options: OpportunityFilterOptions(
                          groups: [
                            'Grupo Mercantil',
                            'Grupo Andino',
                            'Grupo Caribe',
                          ],
                          products: [
                            'Crédito hipotecario',
                            'Crédito personal',
                            'Crédito automotriz',
                          ],
                          sectors: ['Banca personal', 'Comercio'],
                          contactTypes: ['Presencial', 'Telefónico'],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            WidgetbookComponent(
              name: 'OpportunityTable',
              useCases: [
                WidgetbookUseCase(
                  name: 'listDefault',
                  builder: (context) => _themed(
                    const OpportunityTable(
                      rows: [
                        Opportunity(
                          campaignDate: '28/09/2026',
                          clientName: 'Valeria Gómez',
                          clientId: 'V-19.884.556',
                          product: 'Crédito hipotecario',
                          status: OpportunityStatus(id: 4, label: 'Análisis'),
                          sector: 'Banca personal',
                          economicGroup: 'Grupo Mercantil',
                          lastManagementDate: '25/09/2026',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
