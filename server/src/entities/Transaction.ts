import {
  Entity,
  PrimaryColumn,
  Column,
  CreateDateColumn,
  UpdateDateColumn,
  Index,
} from 'typeorm';

/** Completed rent/sale deals + platform commission (Phase 4). */
@Entity('transactions')
export class DealTransaction {
  @PrimaryColumn('uuid')
  id!: string;

  @Index()
  @Column('uuid')
  listingId!: string;

  @Column({ type: 'varchar', length: 255, default: '' })
  listingTitle!: string;

  @Index()
  @Column('uuid')
  ownerId!: string;

  @Column('uuid', { nullable: true })
  tenantId!: string | null;

  /** rent | sale */
  @Column({ default: 'rent' })
  dealType!: string;

  @Column({ type: 'decimal', precision: 12, scale: 2 })
  amount!: number;

  @Column({ default: 'USD' })
  currency!: string;

  @Column({ type: 'decimal', precision: 12, scale: 2, default: 0 })
  commissionAmount!: number;

  @Column({ type: 'decimal', precision: 5, scale: 2, default: 5 })
  commissionPercent!: number;

  /** pending | completed | disputed | refunded */
  @Column({ default: 'pending' })
  status!: string;

  @Column({ type: 'varchar', length: 255, nullable: true })
  paymentReference!: string | null;

  /** Stripe PaymentIntent / Transfer id when Connect is used. */
  @Column({ type: 'varchar', length: 255, nullable: true })
  stripePaymentId!: string | null;

  @Column({ type: 'varchar', length: 255, nullable: true })
  stripeTransferId!: string | null;

  @Column({ type: 'text', default: '' })
  notes!: string;

  @CreateDateColumn()
  createdAt!: Date;

  @UpdateDateColumn()
  updatedAt!: Date;

  @Column({ type: 'timestamptz', nullable: true })
  completedAt!: Date | null;
}
