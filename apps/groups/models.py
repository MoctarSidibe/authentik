from django.db import models
from django.utils.translation import gettext_lazy as _
from apps.users.models import User


class Group(models.Model):
    """
    Modèle groupe pour organiser les utilisateurs
    """
    name = models.CharField(_('nom'), max_length=100, unique=True)
    description = models.TextField(_('description'), blank=True)
    users = models.ManyToManyField(User, verbose_name=_('utilisateurs'), blank=True)
    created_at = models.DateTimeField(_('créé le'), auto_now_add=True)
    updated_at = models.DateTimeField(_('modifié le'), auto_now=True)
    
    class Meta:
        verbose_name = _('groupe')
        verbose_name_plural = _('groupes')
        ordering = ['name']
    
    def __str__(self):
        return self.name
