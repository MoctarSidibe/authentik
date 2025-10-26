from django.shortcuts import render
from django.contrib.auth.decorators import login_required
from django.utils.translation import gettext_lazy as _


def home_view(request):
    """
    Vue d'accueil
    """
    context = {
        'title': _('Accueil - Authentik IAM'),
        'welcome_message': _('Bienvenue dans le système de gestion des identités et des accès'),
    }
    return render(request, 'frontend/home.html', context)


@login_required
def dashboard_view(request):
    """
    Tableau de bord principal
    """
    context = {
        'title': _('Tableau de bord'),
        'user': request.user,
    }
    return render(request, 'frontend/dashboard.html', context)


@login_required
def users_view(request):
    """
    Vue de gestion des utilisateurs
    """
    context = {
        'title': _('Gestion des utilisateurs'),
    }
    return render(request, 'frontend/users.html', context)


@login_required
def groups_view(request):
    """
    Vue de gestion des groupes
    """
    context = {
        'title': _('Gestion des groupes'),
    }
    return render(request, 'frontend/groups.html', context)


@login_required
def permissions_view(request):
    """
    Vue de gestion des permissions
    """
    context = {
        'title': _('Gestion des permissions'),
    }
    return render(request, 'frontend/permissions.html', context)


@login_required
def audit_logs_view(request):
    """
    Vue des journaux d'audit
    """
    context = {
        'title': _('Journaux d\'audit'),
    }
    return render(request, 'frontend/audit_logs.html', context)
